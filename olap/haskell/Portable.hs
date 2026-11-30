{-# LANGUAGE MagicHash #-}
-- v7 : niveau portable du banc OLAP en Haskell (olap/SPEC.md, 7), compilé sous le nom Level : ce que le niveau
-- spécialisé ajoute, et que Olap.hs nomme sous « special », est ici sans effet. Special.hs définit les mêmes noms.
module Level (levelName, special, prefetch, withSkipBuffer, searchSkip, dot) where

import Data.Word
import Foreign.Ptr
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

-- Produit scalaire de deux vecteurs de VK (128 composantes), en simple précision, lus à leurs adresses. Huit voies :
-- la composante k va à l'accumulateur k mod 8 ; puis réduction par moitiés. Huit accumulateurs stricts, que le
-- compilateur garde en registres.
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
