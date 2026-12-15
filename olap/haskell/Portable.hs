{-# LANGUAGE BangPatterns, MagicHash #-}
-- v7 : niveau portable du banc OLAP en Haskell (olap/SPEC.md, 7), compilé sous le nom Level : ce que le niveau
-- spécialisé ajoute, et que Olap.hs nomme sous « special », est ici sans effet. Special.hs définit les mêmes noms.
module Level (levelName, special, prefetch, withSkipBuffer, searchSkip, dot, vkFront, vkTranspose, vkOne, vkMany, vkClose)
  where

import Data.Bits
import Data.Word
import Foreign.Ptr
import Foreign.Storable
import GHC.Exts

levelName :: String
levelName = "p"

special :: Bool
special = False
{-# INLINE special #-}

prefetch :: Ptr a -> IO ()
prefetch _ = return ()
{-# INLINE prefetch #-}

withSkipBuffer :: (Ptr Word64 -> IO a) -> IO a
withSkipBuffer f = f nullPtr
{-# INLINE withSkipBuffer #-}

searchSkip :: Ptr Word8 -> Int -> Int -> Int -> Word8 -> Word8 -> Ptr Word64 -> IO Int
searchSkip _ i _ _ _ _ _ = return i
{-# INLINE searchSkip #-}

-- Produit scalaire de deux vecteurs de VK (128 composantes), en simple précision, lus à leurs adresses ; il sert aux
-- normes. Huit voies : la composante k va à l'accumulateur k mod 8 ; puis réduction par moitiés. Huit accumulateurs
-- stricts, que le compilateur garde en registres.
dot :: Ptr Float -> Ptr Float -> Float
dot (Ptr a) (Ptr b) = go 0# 0.0# 0.0# 0.0# 0.0# 0.0# 0.0# 0.0# 0.0#
  where
    go k s0 s1 s2 s3 s4 s5 s6 s7
      | isTrue# (k >=# 128#) =
          F# (((s0 `plusFloat#` s4) `plusFloat#` (s2 `plusFloat#` s6)) `plusFloat#` ((s1 `plusFloat#` s5) `plusFloat#` (s3 `plusFloat#` s7)))
      | otherwise =
          go (k +# 8#) (s0 `plusFloat#` p k) (s1 `plusFloat#` p (k +# 1#)) (s2 `plusFloat#` p (k +# 2#))
             (s3 `plusFloat#` p (k +# 3#)) (s4 `plusFloat#` p (k +# 4#)) (s5 `plusFloat#` p (k +# 5#))
             (s6 `plusFloat#` p (k +# 6#)) (s7 `plusFloat#` p (k +# 7#))
    p i = indexFloatOffAddr# a i `timesFloat#` indexFloatOffAddr# b i
{-# INLINE dot #-}

-- Tranche transposée de VK (SPEC, 4.9) : t porte les 64 vecteurs d'une tranche composante par composante
-- (t[k * 64 + j] = composante k du vecteur j), une tranche incomplète complétée par des zéros. La copie va rangée
-- par rangée.
vkFront :: Int
vkFront = 2  -- requêtes menées de front devant une tranche

vkTranspose :: Ptr Float -> Int -> Ptr Float -> IO ()
vkTranspose v n t = rows 0
  where
    rows !k
      | k >= 128 = return ()
      | otherwise = cols k 0 >> rows (k + 1)
    cols !k !j
      | j >= 64 = return ()
      | j < n = peekElemOff v (j * 128 + k) >>= pokeElemOff t (k * 64 + j) >> cols k (j + 1)
      | otherwise = pokeElemOff t (k * 64 + j) 0 >> cols k (j + 1)

-- Distances d'une requête, puis de deux menées de front, aux 64 vecteurs de la tranche. Le compilateur ne vectorise
-- pas la rangée : la tranche est parcourue quatre vecteurs à la fois, voisins dans chaque rangée, et leurs
-- accumulateurs stricts, huit à deux requêtes, restent dans des registres ; chaque case de la tranche, lue une fois,
-- sert les deux requêtes. La tranche est récrite d'un appel à l'autre : elle est lue dans IO, non comme une valeur.
vkOne :: Ptr Float -> Ptr Float -> Ptr Float -> Ptr Float -> Ptr Float -> IO ()
vkOne t q norm qn dist = do
  n0 <- peek qn
  let groups !j
        | j >= 64 = return ()
        | otherwise = go j 0 0 0 0 0 >> groups (j + 4)
      go :: Int -> Int -> Float -> Float -> Float -> Float -> IO ()
      go !j !k !a0 !a1 !a2 !a3
        | k >= 128 = put j a0 >> put (j + 1) a1 >> put (j + 2) a2 >> put (j + 3) a3
        | otherwise = do
            x <- peekElemOff q k
            let o = k * 64 + j
            r0 <- peekElemOff t o
            r1 <- peekElemOff t (o + 1)
            r2 <- peekElemOff t (o + 2)
            r3 <- peekElemOff t (o + 3)
            go j (k + 1) (a0 + x * r0) (a1 + x * r1) (a2 + x * r2) (a3 + x * r3)
      put !i !a = peekElemOff norm i >>= \ni -> pokeElemOff dist i (n0 + ni - 2 * a)
  groups 0

vkMany :: Ptr Float -> Ptr Float -> Ptr Float -> Ptr Float -> Ptr Float -> IO ()
vkMany t q norm qn dist = do
  n0 <- peek qn
  n1 <- peekElemOff qn 1
  let groups !j
        | j >= 64 = return ()
        | otherwise = go j 0 0 0 0 0 0 0 0 0 >> groups (j + 4)
      go :: Int -> Int -> Float -> Float -> Float -> Float -> Float -> Float -> Float -> Float -> IO ()
      go !j !k !a0 !a1 !a2 !a3 !b0 !b1 !b2 !b3
        | k >= 128 = do
            put n0 j a0 >> put n0 (j + 1) a1 >> put n0 (j + 2) a2 >> put n0 (j + 3) a3
            put n1 (64 + j) b0 >> put n1 (65 + j) b1 >> put n1 (66 + j) b2 >> put n1 (67 + j) b3
        | otherwise = do
            x <- peekElemOff q k
            y <- peekElemOff q (128 + k)
            let o = k * 64 + j
            r0 <- peekElemOff t o
            r1 <- peekElemOff t (o + 1)
            r2 <- peekElemOff t (o + 2)
            r3 <- peekElemOff t (o + 3)
            go j (k + 1) (a0 + x * r0) (a1 + x * r1) (a2 + x * r2) (a3 + x * r3)
               (b0 + y * r0) (b1 + y * r1) (b2 + y * r2) (b3 + y * r3)
      put !nq !i !a = peekElemOff norm (i .&. 63) >>= \ni -> pokeElemOff dist i (nq + ni - 2 * a)
  groups 0

-- Une distance de la tranche atteint-elle w ? Ce niveau n'a pas de quoi le savoir plus vite qu'en les lisant une à
-- une, ce que fait déjà leur présentation aux dix meilleurs : toujours vrai.
vkClose :: Ptr Float -> Float -> IO Bool
vkClose _ _ = return True
{-# INLINE vkClose #-}
