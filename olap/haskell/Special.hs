{-# LANGUAGE BangPatterns, MagicHash, UnboxedTuples #-}
-- v7 : niveau spécialisé du banc OLAP en Haskell (olap/SPEC.md, 7), compilé sous le nom Level à la place de
-- Portable.hs. Les primitives vectorielles de GHC s'arrêtent à l'arithmétique : lecture, écriture, diffusion d'une
-- valeur, somme, différence, produit, quotient, reste. Ni comparaison, ni masque, ni décalage, ni permutation, ni
-- compression, ni écriture non temporelle. De ce que spécialise la référence, ce niveau n'écrit donc que :
--
--   3. la recherche de sous-chaîne : premier et dernier octet de l'aiguille comparés à 64 positions à la fois, pour
--      sauter d'un trait celles d'où ne part aucune candidate ;
--   5. le préchargement des cases et des octets à venir dans les agrégations et les sondes (dans Olap.hs, sous
--      special).
--
-- Le décodage, la sélection, l'agrégation de T1 et la répartition restent ceux du niveau portable.
module Level (levelName, special, prefetch, withSkipBuffer, searchSkip) where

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
