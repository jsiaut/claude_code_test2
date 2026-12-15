{-# LANGUAGE BangPatterns, MagicHash, UnboxedTuples #-}
-- v7 : niveau spécialisé du banc OLAP en Haskell (olap/SPEC.md, 7), compilé sous le nom Level à la place de
-- Portable.hs. Les primitives vectorielles de GHC s'arrêtent presque à l'arithmétique : lecture, écriture, diffusion
-- d'une valeur, somme, différence, produit, quotient, reste (GHC.Exts) ; minimum, maximum, multiplication-addition
-- fusionnée et permutation à indices constants (GHC.Prim, que GHC.Exts ne reprend pas). Ni comparaison, ni masque,
-- ni décalage, ni permutation par une variable, ni compression, ni réduction, ni écriture non temporelle. De ce que
-- spécialise la référence, ce niveau n'écrit donc que :
--
--   3. la recherche de sous-chaîne : premier et dernier octet de l'aiguille comparés à 64 positions à la fois, pour
--      sauter d'un trait celles d'où ne part aucune candidate ;
--   5. le préchargement des cases et des octets à venir dans les agrégations et les sondes (dans Olap.hs, sous
--      special) ;
--   6. VK : la tranche transposée par registres, quatre requêtes de front ; faute de comparaison, le filtre des
--      candidats passe par le minimum des distances ; pour les normes, le produit scalaire à seize voies dans un
--      registre, multiplication et addition fusionnées, réduction par moitiés dans le registre.
--
-- Le décodage, la sélection, l'agrégation de T1, la répartition et la somme préfixe restent ceux du niveau portable.
module Level (levelName, special, prefetch, withSkipBuffer, searchSkip, dot, vkFront, vkTranspose, vkOne, vkMany, vkClose)
  where

import Data.Bits
import Data.Word
import Foreign.Marshal.Alloc (allocaBytesAligned)
import Foreign.Ptr
import Foreign.Storable
import GHC.Exts
import GHC.Prim (fmaddFloatX16#, minFloatX16#, shuffleFloatX16#)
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

-- Produit scalaire de deux vecteurs de VK (128 composantes) lus à leurs adresses : seize voies dans un registre, un
-- produit puis sept multiplications-additions fusionnées. La réduction par moitiés reste dans le registre : quatre
-- permutations à indices constants amènent la voie j + h sur la voie j (h = 8, 4, 2, 1), et une seule voie en sort.
dot :: Ptr Float -> Ptr Float -> Float
dot (Ptr a) (Ptr b) = F# r
  where
    at p i = indexFloatOffAddrAsFloatX16# p i
    !s0 = timesFloatX16# (at a 0#) (at b 0#)
    !s1 = fmaddFloatX16# (at a 16#) (at b 16#) s0
    !s2 = fmaddFloatX16# (at a 32#) (at b 32#) s1
    !s3 = fmaddFloatX16# (at a 48#) (at b 48#) s2
    !s4 = fmaddFloatX16# (at a 64#) (at b 64#) s3
    !s5 = fmaddFloatX16# (at a 80#) (at b 80#) s4
    !s6 = fmaddFloatX16# (at a 96#) (at b 96#) s5
    !s7 = fmaddFloatX16# (at a 112#) (at b 112#) s6
    !h8 = plusFloatX16# s7 (shuffleFloatX16# s7 s7
      (# 8#, 9#, 10#, 11#, 12#, 13#, 14#, 15#, 0#, 1#, 2#, 3#, 4#, 5#, 6#, 7# #))
    !h4 = plusFloatX16# h8 (shuffleFloatX16# h8 h8
      (# 4#, 5#, 6#, 7#, 8#, 9#, 10#, 11#, 12#, 13#, 14#, 15#, 0#, 1#, 2#, 3# #))
    !h2 = plusFloatX16# h4 (shuffleFloatX16# h4 h4
      (# 2#, 3#, 4#, 5#, 6#, 7#, 8#, 9#, 10#, 11#, 12#, 13#, 14#, 15#, 0#, 1# #))
    !h1 = plusFloatX16# h2 (shuffleFloatX16# h2 h2
      (# 1#, 2#, 3#, 4#, 5#, 6#, 7#, 8#, 9#, 10#, 11#, 12#, 13#, 14#, 15#, 0# #))
    !(# r, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _ #) = unpackFloatX16# h1
{-# INLINE dot #-}

-- Tranche transposée de VK (SPEC, 4.9) : t porte les 64 vecteurs d'une tranche composante par composante, quatre
-- registres par rangée. Seize vecteurs sur seize composantes se transposent dans les registres : voies entrelacées
-- par paires, puis par quatre, puis quarts de registre échangés ; chaque étape est une permutation de deux registres
-- à indices constants (16 et plus : le second registre).
vkFront :: Int
vkFront = 4  -- requêtes menées de front devant une tranche

pairsLow, pairsHigh, foursLow, foursHigh, quartersEven, quartersOdd :: FloatX16# -> FloatX16# -> FloatX16#
pairsLow a b = shuffleFloatX16# a b (# 0#, 16#, 1#, 17#, 4#, 20#, 5#, 21#, 8#, 24#, 9#, 25#, 12#, 28#, 13#, 29# #)
pairsHigh a b = shuffleFloatX16# a b (# 2#, 18#, 3#, 19#, 6#, 22#, 7#, 23#, 10#, 26#, 11#, 27#, 14#, 30#, 15#, 31# #)
foursLow a b = shuffleFloatX16# a b (# 0#, 1#, 16#, 17#, 4#, 5#, 20#, 21#, 8#, 9#, 24#, 25#, 12#, 13#, 28#, 29# #)
foursHigh a b = shuffleFloatX16# a b (# 2#, 3#, 18#, 19#, 6#, 7#, 22#, 23#, 10#, 11#, 26#, 27#, 14#, 15#, 30#, 31# #)
quartersEven a b = shuffleFloatX16# a b (# 0#, 1#, 2#, 3#, 8#, 9#, 10#, 11#, 16#, 17#, 18#, 19#, 24#, 25#, 26#, 27# #)
quartersOdd a b = shuffleFloatX16# a b (# 4#, 5#, 6#, 7#, 12#, 13#, 14#, 15#, 20#, 21#, 22#, 23#, 28#, 29#, 30#, 31# #)
{-# INLINE pairsLow #-}
{-# INLINE pairsHigh #-}
{-# INLINE foursLow #-}
{-# INLINE foursHigh #-}
{-# INLINE quartersEven #-}
{-# INLINE quartersOdd #-}

vkTranspose :: Ptr Float -> Int -> Ptr Float -> IO ()
vkTranspose pv@(Ptr v) n pt@(Ptr t)
  | n < 64 = rows 0  -- tranche incomplète, la dernière d'une table : copie, complétée par des zéros
  | otherwise = IO (\s -> (# blocks 0# 0# s, () #))
  where
    rows !k
      | k >= 128 = return ()
      | otherwise = cols k 0 >> rows (k + 1)
    cols !k !j
      | j >= 64 = return ()
      | j < n = peekElemOff pv (j * 128 + k) >>= pokeElemOff pt (k * 64 + j) >> cols k (j + 1)
      | otherwise = pokeElemOff pt (k * 64 + j) 0 >> cols k (j + 1)
    -- blocs de seize vecteurs (jb) sur seize composantes (kb)
    blocks jb kb s
      | isTrue# (jb >=# 64#) = s
      | isTrue# (kb >=# 128#) = blocks (jb +# 16#) 0# s
      | otherwise = blocks jb (kb +# 16#) (block jb kb s)
    -- Quatre vecteurs qui se suivent à partir du rang p, entrelacés par paires puis par quatre : quatre registres.
    weave p =
      let !r0 = indexFloatOffAddrAsFloatX16# v p
          !r1 = indexFloatOffAddrAsFloatX16# v (p +# 128#)
          !r2 = indexFloatOffAddrAsFloatX16# v (p +# 256#)
          !r3 = indexFloatOffAddrAsFloatX16# v (p +# 384#)
          !lo01 = pairsLow r0 r1
          !hi01 = pairsHigh r0 r1
          !lo23 = pairsLow r2 r3
          !hi23 = pairsHigh r2 r3
      in (# foursLow lo01 lo23, foursHigh lo01 lo23, foursLow hi01 hi23, foursHigh hi01 hi23 #)
    -- Quarts de registre échangés entre a, b, c et d : quatre rangées, écrites en o, o + 4 rangées, o + 8 et o + 12.
    quarters o a b c d s =
      let !abLo = quartersEven a b
          !abHi = quartersOdd a b
          !cdLo = quartersEven c d
          !cdHi = quartersOdd c d
      in case writeFloatOffAddrAsFloatX16# t o (quartersEven abLo cdLo) s of
           s1 -> case writeFloatOffAddrAsFloatX16# t (o +# 256#) (quartersEven abHi cdHi) s1 of
             s2 -> case writeFloatOffAddrAsFloatX16# t (o +# 512#) (quartersOdd abLo cdLo) s2 of
               s3 -> writeFloatOffAddrAsFloatX16# t (o +# 768#) (quartersOdd abHi cdHi) s3
    block jb kb s =
      let p = jb *# 128# +# kb
          o = kb *# 64# +# jb
          !(# a0, a1, a2, a3 #) = weave p
          !(# b0, b1, b2, b3 #) = weave (p +# 512#)
          !(# c0, c1, c2, c3 #) = weave (p +# 1024#)
          !(# d0, d1, d2, d3 #) = weave (p +# 1536#)
      in case quarters o a0 b0 c0 d0 s of
           s1 -> case quarters (o +# 64#) a1 b1 c1 d1 s1 of
             s2 -> case quarters (o +# 128#) a2 b2 c2 d2 s2 of
               s3 -> quarters (o +# 192#) a3 b3 c3 d3 s3

-- Les distances d'une requête : norme de la requête + normes des vecteurs - 2 x ses quatre registres de produits,
-- écrites à partir du rang o de dist. Les normes et les distances changent d'un appel à l'autre : elles sont lues et
-- écrites dans l'état, non comme des valeurs.
vkDist :: Addr# -> Float# -> Addr# -> Int# -> FloatX16# -> FloatX16# -> FloatX16# -> FloatX16# -> State# RealWorld
       -> State# RealWorld
vkDist norm qn dist o s0 s1 s2 s3 st =
  let !n = broadcastFloatX16# qn
      !two = broadcastFloatX16# -2.0#
      put i x s = case readFloatOffAddrAsFloatX16# norm i s of
        (# s', ni #) -> writeFloatOffAddrAsFloatX16# dist (o +# i) (fmaddFloatX16# two x (plusFloatX16# n ni)) s'
  in put 48# s3 (put 32# s2 (put 16# s1 (put 0# s0 st)))
{-# INLINE vkDist #-}

-- Distances d'une requête aux 64 vecteurs de la tranche. Chaque composante de la requête, diffusée dans un registre,
-- multiplie une rangée de t ; quatre registres d'accumulateurs sont ses 64 produits scalaires, sans réduction.
vkOne :: Ptr Float -> Ptr Float -> Ptr Float -> Ptr Float -> Ptr Float -> IO ()
vkOne (Ptr t) (Ptr q) (Ptr norm) (Ptr qn) (Ptr dist) = IO (\s -> (# go 0# z z z z s, () #))
  where
    !z = broadcastFloatX16# 0.0#
    row k i s = readFloatOffAddrAsFloatX16# t (k *# 64# +# i) s
    go k a0 a1 a2 a3 s
      | isTrue# (k >=# 128#) = case readFloatOffAddr# qn 0# s of (# s', n0 #) -> vkDist norm n0 dist 0# a0 a1 a2 a3 s'
      | otherwise =
          case row k 0# s of { (# s1, t0 #) -> case row k 16# s1 of { (# s2, t1 #) ->
          case row k 32# s2 of { (# s3, t2 #) -> case row k 48# s3 of { (# s4, t3 #) ->
          let !x = broadcastFloatX16# (indexFloatOffAddr# q k)
          in go (k +# 1#) (fmaddFloatX16# x t0 a0) (fmaddFloatX16# x t1 a1) (fmaddFloatX16# x t2 a2)
                (fmaddFloatX16# x t3 a3) s4 }}}}

-- Les mêmes, pour quatre requêtes qui se suivent, menées de front : chaque rangée, lue une fois, sert les quatre.
vkMany :: Ptr Float -> Ptr Float -> Ptr Float -> Ptr Float -> Ptr Float -> IO ()
vkMany (Ptr t) (Ptr q) (Ptr norm) (Ptr qn) (Ptr dist) = IO (\s -> (# go 0# z z z z z z z z z z z z z z z z s, () #))
  where
    !z = broadcastFloatX16# 0.0#
    row k i s = readFloatOffAddrAsFloatX16# t (k *# 64# +# i) s
    go k a0 a1 a2 a3 b0 b1 b2 b3 c0 c1 c2 c3 d0 d1 d2 d3 s
      | isTrue# (k >=# 128#) =
          case readFloatOffAddr# qn 0# s of { (# s1, n0 #) -> case readFloatOffAddr# qn 1# s1 of { (# s2, n1 #) ->
          case readFloatOffAddr# qn 2# s2 of { (# s3, n2 #) -> case readFloatOffAddr# qn 3# s3 of { (# s4, n3 #) ->
          vkDist norm n3 dist 192# d0 d1 d2 d3 (vkDist norm n2 dist 128# c0 c1 c2 c3
            (vkDist norm n1 dist 64# b0 b1 b2 b3 (vkDist norm n0 dist 0# a0 a1 a2 a3 s4))) }}}}
      | otherwise =
          case row k 0# s of { (# s1, t0 #) -> case row k 16# s1 of { (# s2, t1 #) ->
          case row k 32# s2 of { (# s3, t2 #) -> case row k 48# s3 of { (# s4, t3 #) ->
          let !w = broadcastFloatX16# (indexFloatOffAddr# q k)
              !x = broadcastFloatX16# (indexFloatOffAddr# q (k +# 128#))
              !y = broadcastFloatX16# (indexFloatOffAddr# q (k +# 256#))
              !v = broadcastFloatX16# (indexFloatOffAddr# q (k +# 384#))
          in go (k +# 1#)
                (fmaddFloatX16# w t0 a0) (fmaddFloatX16# w t1 a1) (fmaddFloatX16# w t2 a2) (fmaddFloatX16# w t3 a3)
                (fmaddFloatX16# x t0 b0) (fmaddFloatX16# x t1 b1) (fmaddFloatX16# x t2 b2) (fmaddFloatX16# x t3 b3)
                (fmaddFloatX16# y t0 c0) (fmaddFloatX16# y t1 c1) (fmaddFloatX16# y t2 c2) (fmaddFloatX16# y t3 c3)
                (fmaddFloatX16# v t0 d0) (fmaddFloatX16# v t1 d1) (fmaddFloatX16# v t2 d2) (fmaddFloatX16# v t3 d3)
                s4 }}}}

-- Une distance de la tranche atteint-elle w ? Les primitives n'ont ni comparaison ni masque, mais elles ont le
-- minimum : celui des 64 distances, réduit par moitiés dans le registre comme la somme du produit scalaire, est
-- comparé à w.
vkClose :: Ptr Float -> Float -> IO Bool
vkClose (Ptr d) (F# w) = IO (\s ->
  case readFloatOffAddrAsFloatX16# d 0# s of { (# s1, d0 #) -> case readFloatOffAddrAsFloatX16# d 16# s1 of { (# s2, d1 #) ->
  case readFloatOffAddrAsFloatX16# d 32# s2 of { (# s3, d2 #) -> case readFloatOffAddrAsFloatX16# d 48# s3 of { (# s4, d3 #) ->
  let !m = minFloatX16# (minFloatX16# d0 d1) (minFloatX16# d2 d3)
      !h8 = minFloatX16# m (shuffleFloatX16# m m
        (# 8#, 9#, 10#, 11#, 12#, 13#, 14#, 15#, 0#, 1#, 2#, 3#, 4#, 5#, 6#, 7# #))
      !h4 = minFloatX16# h8 (shuffleFloatX16# h8 h8
        (# 4#, 5#, 6#, 7#, 8#, 9#, 10#, 11#, 12#, 13#, 14#, 15#, 0#, 1#, 2#, 3# #))
      !h2 = minFloatX16# h4 (shuffleFloatX16# h4 h4
        (# 2#, 3#, 4#, 5#, 6#, 7#, 8#, 9#, 10#, 11#, 12#, 13#, 14#, 15#, 0#, 1# #))
      !h1 = minFloatX16# h2 (shuffleFloatX16# h2 h2
        (# 1#, 2#, 3#, 4#, 5#, 6#, 7#, 8#, 9#, 10#, 11#, 12#, 13#, 14#, 15#, 0# #))
      !(# r, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _ #) = unpackFloatX16# h1
  in (# s4, isTrue# (r `leFloat#` w) #) }}}})
{-# INLINE vkClose #-}
