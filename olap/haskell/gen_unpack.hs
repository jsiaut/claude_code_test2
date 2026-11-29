-- Engendre UnpackGen.hs : une routine de décodage par largeur (voir build.sh). Le langage ne déroule pas de boucle à
-- la compilation ; le texte des routines est écrit par ce programme. Un groupe de 64 valeurs occupe W mots ; la
-- routine lit ses mots, puis écrit ses 64 valeurs, dont les positions sont des constantes. Largeurs de 8, 16 et
-- 32 bits : chaque valeur est lue telle quelle.
module Main (main) where

import Data.Bits (shiftL, shiftR, (.&.))
import System.IO (hSetEncoding, stdout, utf8)

main :: IO ()
main = hSetEncoding stdout utf8 >> putStr (header ++ concatMap routine [1 .. 32] ++ dispatch)

header :: String
header =
  unlines
    [ "-- Code engendré par gen_unpack.hs ; ne pas modifier."
    , "{-# LANGUAGE BangPatterns #-}"
    , "module UnpackGen (unpackWidth) where"
    , ""
    , "import Data.Bits (unsafeShiftL, unsafeShiftR, (.&.), (.|.))"
    , "import Data.Int (Int32)"
    , "import Data.Word (Word16, Word32, Word64, Word8)"
    , "import Foreign.Ptr (Ptr, plusPtr)"
    , "import Foreign.Storable (peekByteOff, pokeByteOff)"
    ]

routine :: Int -> String
routine w =
  unlines $
    [ ""
    , "unpack" ++ show w ++ " :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()"
    , "unpack" ++ show w ++ " !inp !out !n !base = go inp out 0"
    , "  where"
    , "    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()"
    , "    go !i !o !g"
    , "      | g >= n = return ()"
    , "      | otherwise = do"
    ]
      ++ body
      ++ ["          go (i `plusPtr` " ++ show (8 * w) ++ ") (o `plusPtr` 256) (g + 64)"]
  where
    put j v = "          pokeByteOff o " ++ show (4 * j) ++ " (" ++ v ++ " + base)"
    body
      | w == 32 = concat [["          v" ++ show j ++ " <- peekByteOff i " ++ show (4 * j) ++ " :: IO Int32", put j ("v" ++ show j)] | j <- [0 .. 63 :: Int]]
      | w == 8 || w == 16 =
          concat
            [ ["          v" ++ show j ++ " <- peekByteOff i " ++ show (j * w `div` 8) ++ " :: IO Word" ++ show w, put j ("fromIntegral v" ++ show j)]
            | j <- [0 .. 63 :: Int]
            ]
      | otherwise =
          ["          w" ++ show k ++ " <- peekByteOff i " ++ show (8 * k) ++ " :: IO Word64" | k <- [0 .. w - 1]]
            ++ [put j ("fromIntegral (" ++ value j ++ " .&. " ++ show (((1 :: Int) `shiftL` w) - 1) ++ ")") | j <- [0 .. 63]]
    value j
      | sh == 0 = "w" ++ show idx
      | sh + w <= 64 = "(w" ++ show idx ++ " `unsafeShiftR` " ++ show sh ++ ")"
      | otherwise = "((w" ++ show idx ++ " `unsafeShiftR` " ++ show sh ++ ") .|. (w" ++ show (idx + 1) ++ " `unsafeShiftL` " ++ show (64 - sh) ++ "))"
      where
        idx = (j * w) `shiftR` 6
        sh = (j * w) .&. 63

dispatch :: String
dispatch =
  unlines $
    [ ""
    , "unpackWidth :: Int -> Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()"
    , "unpackWidth w = case w of"
    ]
      ++ ["  " ++ show w ++ " -> unpack" ++ show w | w <- [1 .. 32 :: Int]]
      ++ ["  _ -> \\_ _ _ _ -> return ()"]
