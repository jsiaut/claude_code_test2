{-# LANGUAGE BangPatterns, MagicHash, UnboxedTuples #-}
-- v7 : niveau spécialisé du banc OLAP en Haskell (olap/SPEC.md, 7), compilé sous le nom Level à la place de
-- Portable.hs. Les primitives vectorielles de GHC s'arrêtent à l'arithmétique : lecture, écriture, diffusion d'une
-- valeur, somme, différence, produit, quotient, reste. Ni comparaison, ni masque, ni décalage, ni permutation, ni
-- compression, ni écriture non temporelle. De ce que spécialise la référence, ce niveau n'écrit donc que :
--
--   3. la recherche de sous-chaîne : premier et dernier octet de l'aiguille comparés à 64 positions à la fois, pour
--      sauter d'un trait celles d'où ne part aucune candidate ;
--   5. le préchargement des cases et des octets à venir dans les agrégations et les sondes (dans Olap.hs, sous
--      special) ;
--   6. le produit scalaire de VK : seize voies dans un registre, produit puis somme (pas de multiplication et
--      addition fusionnées parmi les primitives vectorielles).
--
-- Le décodage, la sélection, l'agrégation de T1, la répartition et la somme préfixe restent ceux du niveau portable.
module Level (levelName, special, prefetch, withSkipBuffer, searchSkip, dot) where

import Data.Bits
import Data.Word
import Foreign.Marshal.Alloc (allocaBytesAligned)
import Foreign.Ptr
import Foreign.Storable
import GHC.Exts
import GHC.IO (IO (..))
import GHC.Word (Word8 (W8#))

levelName :: String
levelName = "s"

special :: Bool
special = True
{-# INLINE special #-}

prefetch :: Ptr a -> IO ()
prefetch (Ptr a) = IO (\s -> (# prefetchAddr3# a 0# s, () #))
{-# INLINE prefetch #-}

-- Tampon de 64 octets où searchSkip dépose ses candidates : un par appel de la recherche d'un bloc.
withSkipBuffer :: (Ptr Word64 -> IO a) -> IO a
withSkipBuffer = allocaBytesAligned 64 64
{-# INLINE withSkipBuffer #-}

-- Candidates parmi les 64 positions qui partent de p : un octet à 1 à chaque position i où p[i] = c0 et
-- p[i + m - 1] = c1. Faute de comparaison vectorielle, l'égalité s'écrit par un quotient : x = c si et seulement si
-- (255 - (x - c)) quot 255 vaut 1 ; LLVM y reconnaît une comparaison. Le produit des deux fait le « et ».
candidates :: Addr# -> Int# -> Word8X64# -> Word8X64# -> Word8X64#
candidates p m c0 c1 = timesWord8X64# (equal (indexWord8OffAddrAsWord8X64# p 0#) c0)
                                      (equal (indexWord8OffAddrAsWord8X64# (plusAddr# p (m -# 1#)) 0#) c1)
  where
    equal x c = let !ff = broadcastWord8X64# (wordToWord8# 255##) in quotWord8X64# (minusWord8X64# ff (minusWord8X64# x c)) ff
{-# INLINE candidates #-}

-- Avance depuis i0 par pas de 64 positions tant qu'aucune n'est candidate. Rend le début du mot de huit positions
-- où est la première candidate, que la boucle par mots de Olap.hs examine ensuite ; ou la position d'où il ne reste
-- plus 64 positions à lire. Les candidates d'un pas passent par le tampon tmp : les primitives n'ont pas de
-- réduction d'un vecteur à un entier.
searchSkip :: Ptr Word8 -> Int -> Int -> Int -> Word8 -> Word8 -> Ptr Word64 -> IO Int
searchSkip (Ptr buf) i0 m@(I# m#) nbytes (W8# c0) (W8# c1) tmp@(Ptr tmp#) = go i0
  where
    !v0 = broadcastWord8X64# c0
    !v1 = broadcastWord8X64# c1
    go !i@(I# i#)
      | i + 64 + m - 1 > nbytes = return i
      | otherwise = do
          IO (\s -> (# writeWord8OffAddrAsWord8X64# tmp# 0# (candidates (plusAddr# buf i#) m# v0 v1) s, () #))
          w <- anyWord 0 0
          if w == 0 then go (i + 64) else firstWord i 0
    anyWord :: Int -> Word64 -> IO Word64
    anyWord !j !acc
      | j == 8 = return acc
      | otherwise = peekElemOff tmp j >>= \w -> anyWord (j + 1) (acc .|. w)
    firstWord :: Int -> Int -> IO Int
    firstWord !i !j = peekElemOff tmp j >>= \w -> if w /= 0 then return (i + 8 * j) else firstWord i (j + 1)

-- Produit scalaire de deux vecteurs de VK (128 composantes) lus à leurs adresses : seize voies dans un registre, huit
-- produits et sept sommes ; puis les seize voies sortent du registre et s'additionnent par moitiés (les primitives
-- n'ont pas de réduction).
dot :: Ptr Float -> Ptr Float -> Float
dot (Ptr a) (Ptr b) = F# ((((t 0# 8#) `plusFloat#` (t 4# 12#)) `plusFloat#` ((t 2# 10#) `plusFloat#` (t 6# 14#)))
                          `plusFloat#` (((t 1# 9#) `plusFloat#` (t 5# 13#)) `plusFloat#` ((t 3# 11#) `plusFloat#` (t 7# 15#))))
  where
    at p i = indexFloatOffAddrAsFloatX16# p i
    !s0 = timesFloatX16# (at a 0#) (at b 0#)
    !s1 = plusFloatX16# s0 (timesFloatX16# (at a 16#) (at b 16#))
    !s2 = plusFloatX16# s1 (timesFloatX16# (at a 32#) (at b 32#))
    !s3 = plusFloatX16# s2 (timesFloatX16# (at a 48#) (at b 48#))
    !s4 = plusFloatX16# s3 (timesFloatX16# (at a 64#) (at b 64#))
    !s5 = plusFloatX16# s4 (timesFloatX16# (at a 80#) (at b 80#))
    !s6 = plusFloatX16# s5 (timesFloatX16# (at a 96#) (at b 96#))
    !s7 = plusFloatX16# s6 (timesFloatX16# (at a 112#) (at b 112#))
    !(# x0, x1, x2, x3, x4, x5, x6, x7, x8, x9, x10, x11, x12, x13, x14, x15 #) = unpackFloatX16# s7
    t i j = lane i `plusFloat#` lane j
    lane :: Int# -> Float#
    lane 0# = x0
    lane 1# = x1
    lane 2# = x2
    lane 3# = x3
    lane 4# = x4
    lane 5# = x5
    lane 6# = x6
    lane 7# = x7
    lane 8# = x8
    lane 9# = x9
    lane 10# = x10
    lane 11# = x11
    lane 12# = x12
    lane 13# = x13
    lane 14# = x14
    lane _ = x15
    {-# INLINE lane #-}
{-# INLINE dot #-}
