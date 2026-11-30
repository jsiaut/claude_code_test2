-- v7 : niveau portable du banc OLAP en Haskell (olap/SPEC.md, 7), compilé sous le nom Level : ce que le niveau
-- spécialisé ajoute, et que Olap.hs nomme sous « special », est ici sans effet. Special.hs définit les mêmes noms.
module Level (levelName, special, prefetch, withSkipBuffer, searchSkip) where

import Data.Word
import Foreign.Ptr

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
