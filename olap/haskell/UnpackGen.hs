-- Code engendré par gen_unpack.hs ; ne pas modifier.
{-# LANGUAGE BangPatterns #-}
module UnpackGen (unpackWidth) where

import Data.Bits (unsafeShiftL, unsafeShiftR, (.&.), (.|.))
import Data.Int (Int32)
import Data.Word (Word16, Word32, Word64, Word8)
import Foreign.Ptr (Ptr, plusPtr)
import Foreign.Storable (peekByteOff, pokeByteOff)

unpack1 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack1 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 1) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 1) .&. 1) + base)
          pokeByteOff o 8 (fromIntegral ((w0 `unsafeShiftR` 2) .&. 1) + base)
          pokeByteOff o 12 (fromIntegral ((w0 `unsafeShiftR` 3) .&. 1) + base)
          pokeByteOff o 16 (fromIntegral ((w0 `unsafeShiftR` 4) .&. 1) + base)
          pokeByteOff o 20 (fromIntegral ((w0 `unsafeShiftR` 5) .&. 1) + base)
          pokeByteOff o 24 (fromIntegral ((w0 `unsafeShiftR` 6) .&. 1) + base)
          pokeByteOff o 28 (fromIntegral ((w0 `unsafeShiftR` 7) .&. 1) + base)
          pokeByteOff o 32 (fromIntegral ((w0 `unsafeShiftR` 8) .&. 1) + base)
          pokeByteOff o 36 (fromIntegral ((w0 `unsafeShiftR` 9) .&. 1) + base)
          pokeByteOff o 40 (fromIntegral ((w0 `unsafeShiftR` 10) .&. 1) + base)
          pokeByteOff o 44 (fromIntegral ((w0 `unsafeShiftR` 11) .&. 1) + base)
          pokeByteOff o 48 (fromIntegral ((w0 `unsafeShiftR` 12) .&. 1) + base)
          pokeByteOff o 52 (fromIntegral ((w0 `unsafeShiftR` 13) .&. 1) + base)
          pokeByteOff o 56 (fromIntegral ((w0 `unsafeShiftR` 14) .&. 1) + base)
          pokeByteOff o 60 (fromIntegral ((w0 `unsafeShiftR` 15) .&. 1) + base)
          pokeByteOff o 64 (fromIntegral ((w0 `unsafeShiftR` 16) .&. 1) + base)
          pokeByteOff o 68 (fromIntegral ((w0 `unsafeShiftR` 17) .&. 1) + base)
          pokeByteOff o 72 (fromIntegral ((w0 `unsafeShiftR` 18) .&. 1) + base)
          pokeByteOff o 76 (fromIntegral ((w0 `unsafeShiftR` 19) .&. 1) + base)
          pokeByteOff o 80 (fromIntegral ((w0 `unsafeShiftR` 20) .&. 1) + base)
          pokeByteOff o 84 (fromIntegral ((w0 `unsafeShiftR` 21) .&. 1) + base)
          pokeByteOff o 88 (fromIntegral ((w0 `unsafeShiftR` 22) .&. 1) + base)
          pokeByteOff o 92 (fromIntegral ((w0 `unsafeShiftR` 23) .&. 1) + base)
          pokeByteOff o 96 (fromIntegral ((w0 `unsafeShiftR` 24) .&. 1) + base)
          pokeByteOff o 100 (fromIntegral ((w0 `unsafeShiftR` 25) .&. 1) + base)
          pokeByteOff o 104 (fromIntegral ((w0 `unsafeShiftR` 26) .&. 1) + base)
          pokeByteOff o 108 (fromIntegral ((w0 `unsafeShiftR` 27) .&. 1) + base)
          pokeByteOff o 112 (fromIntegral ((w0 `unsafeShiftR` 28) .&. 1) + base)
          pokeByteOff o 116 (fromIntegral ((w0 `unsafeShiftR` 29) .&. 1) + base)
          pokeByteOff o 120 (fromIntegral ((w0 `unsafeShiftR` 30) .&. 1) + base)
          pokeByteOff o 124 (fromIntegral ((w0 `unsafeShiftR` 31) .&. 1) + base)
          pokeByteOff o 128 (fromIntegral ((w0 `unsafeShiftR` 32) .&. 1) + base)
          pokeByteOff o 132 (fromIntegral ((w0 `unsafeShiftR` 33) .&. 1) + base)
          pokeByteOff o 136 (fromIntegral ((w0 `unsafeShiftR` 34) .&. 1) + base)
          pokeByteOff o 140 (fromIntegral ((w0 `unsafeShiftR` 35) .&. 1) + base)
          pokeByteOff o 144 (fromIntegral ((w0 `unsafeShiftR` 36) .&. 1) + base)
          pokeByteOff o 148 (fromIntegral ((w0 `unsafeShiftR` 37) .&. 1) + base)
          pokeByteOff o 152 (fromIntegral ((w0 `unsafeShiftR` 38) .&. 1) + base)
          pokeByteOff o 156 (fromIntegral ((w0 `unsafeShiftR` 39) .&. 1) + base)
          pokeByteOff o 160 (fromIntegral ((w0 `unsafeShiftR` 40) .&. 1) + base)
          pokeByteOff o 164 (fromIntegral ((w0 `unsafeShiftR` 41) .&. 1) + base)
          pokeByteOff o 168 (fromIntegral ((w0 `unsafeShiftR` 42) .&. 1) + base)
          pokeByteOff o 172 (fromIntegral ((w0 `unsafeShiftR` 43) .&. 1) + base)
          pokeByteOff o 176 (fromIntegral ((w0 `unsafeShiftR` 44) .&. 1) + base)
          pokeByteOff o 180 (fromIntegral ((w0 `unsafeShiftR` 45) .&. 1) + base)
          pokeByteOff o 184 (fromIntegral ((w0 `unsafeShiftR` 46) .&. 1) + base)
          pokeByteOff o 188 (fromIntegral ((w0 `unsafeShiftR` 47) .&. 1) + base)
          pokeByteOff o 192 (fromIntegral ((w0 `unsafeShiftR` 48) .&. 1) + base)
          pokeByteOff o 196 (fromIntegral ((w0 `unsafeShiftR` 49) .&. 1) + base)
          pokeByteOff o 200 (fromIntegral ((w0 `unsafeShiftR` 50) .&. 1) + base)
          pokeByteOff o 204 (fromIntegral ((w0 `unsafeShiftR` 51) .&. 1) + base)
          pokeByteOff o 208 (fromIntegral ((w0 `unsafeShiftR` 52) .&. 1) + base)
          pokeByteOff o 212 (fromIntegral ((w0 `unsafeShiftR` 53) .&. 1) + base)
          pokeByteOff o 216 (fromIntegral ((w0 `unsafeShiftR` 54) .&. 1) + base)
          pokeByteOff o 220 (fromIntegral ((w0 `unsafeShiftR` 55) .&. 1) + base)
          pokeByteOff o 224 (fromIntegral ((w0 `unsafeShiftR` 56) .&. 1) + base)
          pokeByteOff o 228 (fromIntegral ((w0 `unsafeShiftR` 57) .&. 1) + base)
          pokeByteOff o 232 (fromIntegral ((w0 `unsafeShiftR` 58) .&. 1) + base)
          pokeByteOff o 236 (fromIntegral ((w0 `unsafeShiftR` 59) .&. 1) + base)
          pokeByteOff o 240 (fromIntegral ((w0 `unsafeShiftR` 60) .&. 1) + base)
          pokeByteOff o 244 (fromIntegral ((w0 `unsafeShiftR` 61) .&. 1) + base)
          pokeByteOff o 248 (fromIntegral ((w0 `unsafeShiftR` 62) .&. 1) + base)
          pokeByteOff o 252 (fromIntegral ((w0 `unsafeShiftR` 63) .&. 1) + base)
          go (i `plusPtr` 8) (o `plusPtr` 256) (g + 64)

unpack2 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack2 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 3) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 2) .&. 3) + base)
          pokeByteOff o 8 (fromIntegral ((w0 `unsafeShiftR` 4) .&. 3) + base)
          pokeByteOff o 12 (fromIntegral ((w0 `unsafeShiftR` 6) .&. 3) + base)
          pokeByteOff o 16 (fromIntegral ((w0 `unsafeShiftR` 8) .&. 3) + base)
          pokeByteOff o 20 (fromIntegral ((w0 `unsafeShiftR` 10) .&. 3) + base)
          pokeByteOff o 24 (fromIntegral ((w0 `unsafeShiftR` 12) .&. 3) + base)
          pokeByteOff o 28 (fromIntegral ((w0 `unsafeShiftR` 14) .&. 3) + base)
          pokeByteOff o 32 (fromIntegral ((w0 `unsafeShiftR` 16) .&. 3) + base)
          pokeByteOff o 36 (fromIntegral ((w0 `unsafeShiftR` 18) .&. 3) + base)
          pokeByteOff o 40 (fromIntegral ((w0 `unsafeShiftR` 20) .&. 3) + base)
          pokeByteOff o 44 (fromIntegral ((w0 `unsafeShiftR` 22) .&. 3) + base)
          pokeByteOff o 48 (fromIntegral ((w0 `unsafeShiftR` 24) .&. 3) + base)
          pokeByteOff o 52 (fromIntegral ((w0 `unsafeShiftR` 26) .&. 3) + base)
          pokeByteOff o 56 (fromIntegral ((w0 `unsafeShiftR` 28) .&. 3) + base)
          pokeByteOff o 60 (fromIntegral ((w0 `unsafeShiftR` 30) .&. 3) + base)
          pokeByteOff o 64 (fromIntegral ((w0 `unsafeShiftR` 32) .&. 3) + base)
          pokeByteOff o 68 (fromIntegral ((w0 `unsafeShiftR` 34) .&. 3) + base)
          pokeByteOff o 72 (fromIntegral ((w0 `unsafeShiftR` 36) .&. 3) + base)
          pokeByteOff o 76 (fromIntegral ((w0 `unsafeShiftR` 38) .&. 3) + base)
          pokeByteOff o 80 (fromIntegral ((w0 `unsafeShiftR` 40) .&. 3) + base)
          pokeByteOff o 84 (fromIntegral ((w0 `unsafeShiftR` 42) .&. 3) + base)
          pokeByteOff o 88 (fromIntegral ((w0 `unsafeShiftR` 44) .&. 3) + base)
          pokeByteOff o 92 (fromIntegral ((w0 `unsafeShiftR` 46) .&. 3) + base)
          pokeByteOff o 96 (fromIntegral ((w0 `unsafeShiftR` 48) .&. 3) + base)
          pokeByteOff o 100 (fromIntegral ((w0 `unsafeShiftR` 50) .&. 3) + base)
          pokeByteOff o 104 (fromIntegral ((w0 `unsafeShiftR` 52) .&. 3) + base)
          pokeByteOff o 108 (fromIntegral ((w0 `unsafeShiftR` 54) .&. 3) + base)
          pokeByteOff o 112 (fromIntegral ((w0 `unsafeShiftR` 56) .&. 3) + base)
          pokeByteOff o 116 (fromIntegral ((w0 `unsafeShiftR` 58) .&. 3) + base)
          pokeByteOff o 120 (fromIntegral ((w0 `unsafeShiftR` 60) .&. 3) + base)
          pokeByteOff o 124 (fromIntegral ((w0 `unsafeShiftR` 62) .&. 3) + base)
          pokeByteOff o 128 (fromIntegral (w1 .&. 3) + base)
          pokeByteOff o 132 (fromIntegral ((w1 `unsafeShiftR` 2) .&. 3) + base)
          pokeByteOff o 136 (fromIntegral ((w1 `unsafeShiftR` 4) .&. 3) + base)
          pokeByteOff o 140 (fromIntegral ((w1 `unsafeShiftR` 6) .&. 3) + base)
          pokeByteOff o 144 (fromIntegral ((w1 `unsafeShiftR` 8) .&. 3) + base)
          pokeByteOff o 148 (fromIntegral ((w1 `unsafeShiftR` 10) .&. 3) + base)
          pokeByteOff o 152 (fromIntegral ((w1 `unsafeShiftR` 12) .&. 3) + base)
          pokeByteOff o 156 (fromIntegral ((w1 `unsafeShiftR` 14) .&. 3) + base)
          pokeByteOff o 160 (fromIntegral ((w1 `unsafeShiftR` 16) .&. 3) + base)
          pokeByteOff o 164 (fromIntegral ((w1 `unsafeShiftR` 18) .&. 3) + base)
          pokeByteOff o 168 (fromIntegral ((w1 `unsafeShiftR` 20) .&. 3) + base)
          pokeByteOff o 172 (fromIntegral ((w1 `unsafeShiftR` 22) .&. 3) + base)
          pokeByteOff o 176 (fromIntegral ((w1 `unsafeShiftR` 24) .&. 3) + base)
          pokeByteOff o 180 (fromIntegral ((w1 `unsafeShiftR` 26) .&. 3) + base)
          pokeByteOff o 184 (fromIntegral ((w1 `unsafeShiftR` 28) .&. 3) + base)
          pokeByteOff o 188 (fromIntegral ((w1 `unsafeShiftR` 30) .&. 3) + base)
          pokeByteOff o 192 (fromIntegral ((w1 `unsafeShiftR` 32) .&. 3) + base)
          pokeByteOff o 196 (fromIntegral ((w1 `unsafeShiftR` 34) .&. 3) + base)
          pokeByteOff o 200 (fromIntegral ((w1 `unsafeShiftR` 36) .&. 3) + base)
          pokeByteOff o 204 (fromIntegral ((w1 `unsafeShiftR` 38) .&. 3) + base)
          pokeByteOff o 208 (fromIntegral ((w1 `unsafeShiftR` 40) .&. 3) + base)
          pokeByteOff o 212 (fromIntegral ((w1 `unsafeShiftR` 42) .&. 3) + base)
          pokeByteOff o 216 (fromIntegral ((w1 `unsafeShiftR` 44) .&. 3) + base)
          pokeByteOff o 220 (fromIntegral ((w1 `unsafeShiftR` 46) .&. 3) + base)
          pokeByteOff o 224 (fromIntegral ((w1 `unsafeShiftR` 48) .&. 3) + base)
          pokeByteOff o 228 (fromIntegral ((w1 `unsafeShiftR` 50) .&. 3) + base)
          pokeByteOff o 232 (fromIntegral ((w1 `unsafeShiftR` 52) .&. 3) + base)
          pokeByteOff o 236 (fromIntegral ((w1 `unsafeShiftR` 54) .&. 3) + base)
          pokeByteOff o 240 (fromIntegral ((w1 `unsafeShiftR` 56) .&. 3) + base)
          pokeByteOff o 244 (fromIntegral ((w1 `unsafeShiftR` 58) .&. 3) + base)
          pokeByteOff o 248 (fromIntegral ((w1 `unsafeShiftR` 60) .&. 3) + base)
          pokeByteOff o 252 (fromIntegral ((w1 `unsafeShiftR` 62) .&. 3) + base)
          go (i `plusPtr` 16) (o `plusPtr` 256) (g + 64)

unpack3 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack3 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 7) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 3) .&. 7) + base)
          pokeByteOff o 8 (fromIntegral ((w0 `unsafeShiftR` 6) .&. 7) + base)
          pokeByteOff o 12 (fromIntegral ((w0 `unsafeShiftR` 9) .&. 7) + base)
          pokeByteOff o 16 (fromIntegral ((w0 `unsafeShiftR` 12) .&. 7) + base)
          pokeByteOff o 20 (fromIntegral ((w0 `unsafeShiftR` 15) .&. 7) + base)
          pokeByteOff o 24 (fromIntegral ((w0 `unsafeShiftR` 18) .&. 7) + base)
          pokeByteOff o 28 (fromIntegral ((w0 `unsafeShiftR` 21) .&. 7) + base)
          pokeByteOff o 32 (fromIntegral ((w0 `unsafeShiftR` 24) .&. 7) + base)
          pokeByteOff o 36 (fromIntegral ((w0 `unsafeShiftR` 27) .&. 7) + base)
          pokeByteOff o 40 (fromIntegral ((w0 `unsafeShiftR` 30) .&. 7) + base)
          pokeByteOff o 44 (fromIntegral ((w0 `unsafeShiftR` 33) .&. 7) + base)
          pokeByteOff o 48 (fromIntegral ((w0 `unsafeShiftR` 36) .&. 7) + base)
          pokeByteOff o 52 (fromIntegral ((w0 `unsafeShiftR` 39) .&. 7) + base)
          pokeByteOff o 56 (fromIntegral ((w0 `unsafeShiftR` 42) .&. 7) + base)
          pokeByteOff o 60 (fromIntegral ((w0 `unsafeShiftR` 45) .&. 7) + base)
          pokeByteOff o 64 (fromIntegral ((w0 `unsafeShiftR` 48) .&. 7) + base)
          pokeByteOff o 68 (fromIntegral ((w0 `unsafeShiftR` 51) .&. 7) + base)
          pokeByteOff o 72 (fromIntegral ((w0 `unsafeShiftR` 54) .&. 7) + base)
          pokeByteOff o 76 (fromIntegral ((w0 `unsafeShiftR` 57) .&. 7) + base)
          pokeByteOff o 80 (fromIntegral ((w0 `unsafeShiftR` 60) .&. 7) + base)
          pokeByteOff o 84 (fromIntegral (((w0 `unsafeShiftR` 63) .|. (w1 `unsafeShiftL` 1)) .&. 7) + base)
          pokeByteOff o 88 (fromIntegral ((w1 `unsafeShiftR` 2) .&. 7) + base)
          pokeByteOff o 92 (fromIntegral ((w1 `unsafeShiftR` 5) .&. 7) + base)
          pokeByteOff o 96 (fromIntegral ((w1 `unsafeShiftR` 8) .&. 7) + base)
          pokeByteOff o 100 (fromIntegral ((w1 `unsafeShiftR` 11) .&. 7) + base)
          pokeByteOff o 104 (fromIntegral ((w1 `unsafeShiftR` 14) .&. 7) + base)
          pokeByteOff o 108 (fromIntegral ((w1 `unsafeShiftR` 17) .&. 7) + base)
          pokeByteOff o 112 (fromIntegral ((w1 `unsafeShiftR` 20) .&. 7) + base)
          pokeByteOff o 116 (fromIntegral ((w1 `unsafeShiftR` 23) .&. 7) + base)
          pokeByteOff o 120 (fromIntegral ((w1 `unsafeShiftR` 26) .&. 7) + base)
          pokeByteOff o 124 (fromIntegral ((w1 `unsafeShiftR` 29) .&. 7) + base)
          pokeByteOff o 128 (fromIntegral ((w1 `unsafeShiftR` 32) .&. 7) + base)
          pokeByteOff o 132 (fromIntegral ((w1 `unsafeShiftR` 35) .&. 7) + base)
          pokeByteOff o 136 (fromIntegral ((w1 `unsafeShiftR` 38) .&. 7) + base)
          pokeByteOff o 140 (fromIntegral ((w1 `unsafeShiftR` 41) .&. 7) + base)
          pokeByteOff o 144 (fromIntegral ((w1 `unsafeShiftR` 44) .&. 7) + base)
          pokeByteOff o 148 (fromIntegral ((w1 `unsafeShiftR` 47) .&. 7) + base)
          pokeByteOff o 152 (fromIntegral ((w1 `unsafeShiftR` 50) .&. 7) + base)
          pokeByteOff o 156 (fromIntegral ((w1 `unsafeShiftR` 53) .&. 7) + base)
          pokeByteOff o 160 (fromIntegral ((w1 `unsafeShiftR` 56) .&. 7) + base)
          pokeByteOff o 164 (fromIntegral ((w1 `unsafeShiftR` 59) .&. 7) + base)
          pokeByteOff o 168 (fromIntegral (((w1 `unsafeShiftR` 62) .|. (w2 `unsafeShiftL` 2)) .&. 7) + base)
          pokeByteOff o 172 (fromIntegral ((w2 `unsafeShiftR` 1) .&. 7) + base)
          pokeByteOff o 176 (fromIntegral ((w2 `unsafeShiftR` 4) .&. 7) + base)
          pokeByteOff o 180 (fromIntegral ((w2 `unsafeShiftR` 7) .&. 7) + base)
          pokeByteOff o 184 (fromIntegral ((w2 `unsafeShiftR` 10) .&. 7) + base)
          pokeByteOff o 188 (fromIntegral ((w2 `unsafeShiftR` 13) .&. 7) + base)
          pokeByteOff o 192 (fromIntegral ((w2 `unsafeShiftR` 16) .&. 7) + base)
          pokeByteOff o 196 (fromIntegral ((w2 `unsafeShiftR` 19) .&. 7) + base)
          pokeByteOff o 200 (fromIntegral ((w2 `unsafeShiftR` 22) .&. 7) + base)
          pokeByteOff o 204 (fromIntegral ((w2 `unsafeShiftR` 25) .&. 7) + base)
          pokeByteOff o 208 (fromIntegral ((w2 `unsafeShiftR` 28) .&. 7) + base)
          pokeByteOff o 212 (fromIntegral ((w2 `unsafeShiftR` 31) .&. 7) + base)
          pokeByteOff o 216 (fromIntegral ((w2 `unsafeShiftR` 34) .&. 7) + base)
          pokeByteOff o 220 (fromIntegral ((w2 `unsafeShiftR` 37) .&. 7) + base)
          pokeByteOff o 224 (fromIntegral ((w2 `unsafeShiftR` 40) .&. 7) + base)
          pokeByteOff o 228 (fromIntegral ((w2 `unsafeShiftR` 43) .&. 7) + base)
          pokeByteOff o 232 (fromIntegral ((w2 `unsafeShiftR` 46) .&. 7) + base)
          pokeByteOff o 236 (fromIntegral ((w2 `unsafeShiftR` 49) .&. 7) + base)
          pokeByteOff o 240 (fromIntegral ((w2 `unsafeShiftR` 52) .&. 7) + base)
          pokeByteOff o 244 (fromIntegral ((w2 `unsafeShiftR` 55) .&. 7) + base)
          pokeByteOff o 248 (fromIntegral ((w2 `unsafeShiftR` 58) .&. 7) + base)
          pokeByteOff o 252 (fromIntegral ((w2 `unsafeShiftR` 61) .&. 7) + base)
          go (i `plusPtr` 24) (o `plusPtr` 256) (g + 64)

unpack4 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack4 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 15) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 4) .&. 15) + base)
          pokeByteOff o 8 (fromIntegral ((w0 `unsafeShiftR` 8) .&. 15) + base)
          pokeByteOff o 12 (fromIntegral ((w0 `unsafeShiftR` 12) .&. 15) + base)
          pokeByteOff o 16 (fromIntegral ((w0 `unsafeShiftR` 16) .&. 15) + base)
          pokeByteOff o 20 (fromIntegral ((w0 `unsafeShiftR` 20) .&. 15) + base)
          pokeByteOff o 24 (fromIntegral ((w0 `unsafeShiftR` 24) .&. 15) + base)
          pokeByteOff o 28 (fromIntegral ((w0 `unsafeShiftR` 28) .&. 15) + base)
          pokeByteOff o 32 (fromIntegral ((w0 `unsafeShiftR` 32) .&. 15) + base)
          pokeByteOff o 36 (fromIntegral ((w0 `unsafeShiftR` 36) .&. 15) + base)
          pokeByteOff o 40 (fromIntegral ((w0 `unsafeShiftR` 40) .&. 15) + base)
          pokeByteOff o 44 (fromIntegral ((w0 `unsafeShiftR` 44) .&. 15) + base)
          pokeByteOff o 48 (fromIntegral ((w0 `unsafeShiftR` 48) .&. 15) + base)
          pokeByteOff o 52 (fromIntegral ((w0 `unsafeShiftR` 52) .&. 15) + base)
          pokeByteOff o 56 (fromIntegral ((w0 `unsafeShiftR` 56) .&. 15) + base)
          pokeByteOff o 60 (fromIntegral ((w0 `unsafeShiftR` 60) .&. 15) + base)
          pokeByteOff o 64 (fromIntegral (w1 .&. 15) + base)
          pokeByteOff o 68 (fromIntegral ((w1 `unsafeShiftR` 4) .&. 15) + base)
          pokeByteOff o 72 (fromIntegral ((w1 `unsafeShiftR` 8) .&. 15) + base)
          pokeByteOff o 76 (fromIntegral ((w1 `unsafeShiftR` 12) .&. 15) + base)
          pokeByteOff o 80 (fromIntegral ((w1 `unsafeShiftR` 16) .&. 15) + base)
          pokeByteOff o 84 (fromIntegral ((w1 `unsafeShiftR` 20) .&. 15) + base)
          pokeByteOff o 88 (fromIntegral ((w1 `unsafeShiftR` 24) .&. 15) + base)
          pokeByteOff o 92 (fromIntegral ((w1 `unsafeShiftR` 28) .&. 15) + base)
          pokeByteOff o 96 (fromIntegral ((w1 `unsafeShiftR` 32) .&. 15) + base)
          pokeByteOff o 100 (fromIntegral ((w1 `unsafeShiftR` 36) .&. 15) + base)
          pokeByteOff o 104 (fromIntegral ((w1 `unsafeShiftR` 40) .&. 15) + base)
          pokeByteOff o 108 (fromIntegral ((w1 `unsafeShiftR` 44) .&. 15) + base)
          pokeByteOff o 112 (fromIntegral ((w1 `unsafeShiftR` 48) .&. 15) + base)
          pokeByteOff o 116 (fromIntegral ((w1 `unsafeShiftR` 52) .&. 15) + base)
          pokeByteOff o 120 (fromIntegral ((w1 `unsafeShiftR` 56) .&. 15) + base)
          pokeByteOff o 124 (fromIntegral ((w1 `unsafeShiftR` 60) .&. 15) + base)
          pokeByteOff o 128 (fromIntegral (w2 .&. 15) + base)
          pokeByteOff o 132 (fromIntegral ((w2 `unsafeShiftR` 4) .&. 15) + base)
          pokeByteOff o 136 (fromIntegral ((w2 `unsafeShiftR` 8) .&. 15) + base)
          pokeByteOff o 140 (fromIntegral ((w2 `unsafeShiftR` 12) .&. 15) + base)
          pokeByteOff o 144 (fromIntegral ((w2 `unsafeShiftR` 16) .&. 15) + base)
          pokeByteOff o 148 (fromIntegral ((w2 `unsafeShiftR` 20) .&. 15) + base)
          pokeByteOff o 152 (fromIntegral ((w2 `unsafeShiftR` 24) .&. 15) + base)
          pokeByteOff o 156 (fromIntegral ((w2 `unsafeShiftR` 28) .&. 15) + base)
          pokeByteOff o 160 (fromIntegral ((w2 `unsafeShiftR` 32) .&. 15) + base)
          pokeByteOff o 164 (fromIntegral ((w2 `unsafeShiftR` 36) .&. 15) + base)
          pokeByteOff o 168 (fromIntegral ((w2 `unsafeShiftR` 40) .&. 15) + base)
          pokeByteOff o 172 (fromIntegral ((w2 `unsafeShiftR` 44) .&. 15) + base)
          pokeByteOff o 176 (fromIntegral ((w2 `unsafeShiftR` 48) .&. 15) + base)
          pokeByteOff o 180 (fromIntegral ((w2 `unsafeShiftR` 52) .&. 15) + base)
          pokeByteOff o 184 (fromIntegral ((w2 `unsafeShiftR` 56) .&. 15) + base)
          pokeByteOff o 188 (fromIntegral ((w2 `unsafeShiftR` 60) .&. 15) + base)
          pokeByteOff o 192 (fromIntegral (w3 .&. 15) + base)
          pokeByteOff o 196 (fromIntegral ((w3 `unsafeShiftR` 4) .&. 15) + base)
          pokeByteOff o 200 (fromIntegral ((w3 `unsafeShiftR` 8) .&. 15) + base)
          pokeByteOff o 204 (fromIntegral ((w3 `unsafeShiftR` 12) .&. 15) + base)
          pokeByteOff o 208 (fromIntegral ((w3 `unsafeShiftR` 16) .&. 15) + base)
          pokeByteOff o 212 (fromIntegral ((w3 `unsafeShiftR` 20) .&. 15) + base)
          pokeByteOff o 216 (fromIntegral ((w3 `unsafeShiftR` 24) .&. 15) + base)
          pokeByteOff o 220 (fromIntegral ((w3 `unsafeShiftR` 28) .&. 15) + base)
          pokeByteOff o 224 (fromIntegral ((w3 `unsafeShiftR` 32) .&. 15) + base)
          pokeByteOff o 228 (fromIntegral ((w3 `unsafeShiftR` 36) .&. 15) + base)
          pokeByteOff o 232 (fromIntegral ((w3 `unsafeShiftR` 40) .&. 15) + base)
          pokeByteOff o 236 (fromIntegral ((w3 `unsafeShiftR` 44) .&. 15) + base)
          pokeByteOff o 240 (fromIntegral ((w3 `unsafeShiftR` 48) .&. 15) + base)
          pokeByteOff o 244 (fromIntegral ((w3 `unsafeShiftR` 52) .&. 15) + base)
          pokeByteOff o 248 (fromIntegral ((w3 `unsafeShiftR` 56) .&. 15) + base)
          pokeByteOff o 252 (fromIntegral ((w3 `unsafeShiftR` 60) .&. 15) + base)
          go (i `plusPtr` 32) (o `plusPtr` 256) (g + 64)

unpack5 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack5 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 31) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 5) .&. 31) + base)
          pokeByteOff o 8 (fromIntegral ((w0 `unsafeShiftR` 10) .&. 31) + base)
          pokeByteOff o 12 (fromIntegral ((w0 `unsafeShiftR` 15) .&. 31) + base)
          pokeByteOff o 16 (fromIntegral ((w0 `unsafeShiftR` 20) .&. 31) + base)
          pokeByteOff o 20 (fromIntegral ((w0 `unsafeShiftR` 25) .&. 31) + base)
          pokeByteOff o 24 (fromIntegral ((w0 `unsafeShiftR` 30) .&. 31) + base)
          pokeByteOff o 28 (fromIntegral ((w0 `unsafeShiftR` 35) .&. 31) + base)
          pokeByteOff o 32 (fromIntegral ((w0 `unsafeShiftR` 40) .&. 31) + base)
          pokeByteOff o 36 (fromIntegral ((w0 `unsafeShiftR` 45) .&. 31) + base)
          pokeByteOff o 40 (fromIntegral ((w0 `unsafeShiftR` 50) .&. 31) + base)
          pokeByteOff o 44 (fromIntegral ((w0 `unsafeShiftR` 55) .&. 31) + base)
          pokeByteOff o 48 (fromIntegral (((w0 `unsafeShiftR` 60) .|. (w1 `unsafeShiftL` 4)) .&. 31) + base)
          pokeByteOff o 52 (fromIntegral ((w1 `unsafeShiftR` 1) .&. 31) + base)
          pokeByteOff o 56 (fromIntegral ((w1 `unsafeShiftR` 6) .&. 31) + base)
          pokeByteOff o 60 (fromIntegral ((w1 `unsafeShiftR` 11) .&. 31) + base)
          pokeByteOff o 64 (fromIntegral ((w1 `unsafeShiftR` 16) .&. 31) + base)
          pokeByteOff o 68 (fromIntegral ((w1 `unsafeShiftR` 21) .&. 31) + base)
          pokeByteOff o 72 (fromIntegral ((w1 `unsafeShiftR` 26) .&. 31) + base)
          pokeByteOff o 76 (fromIntegral ((w1 `unsafeShiftR` 31) .&. 31) + base)
          pokeByteOff o 80 (fromIntegral ((w1 `unsafeShiftR` 36) .&. 31) + base)
          pokeByteOff o 84 (fromIntegral ((w1 `unsafeShiftR` 41) .&. 31) + base)
          pokeByteOff o 88 (fromIntegral ((w1 `unsafeShiftR` 46) .&. 31) + base)
          pokeByteOff o 92 (fromIntegral ((w1 `unsafeShiftR` 51) .&. 31) + base)
          pokeByteOff o 96 (fromIntegral ((w1 `unsafeShiftR` 56) .&. 31) + base)
          pokeByteOff o 100 (fromIntegral (((w1 `unsafeShiftR` 61) .|. (w2 `unsafeShiftL` 3)) .&. 31) + base)
          pokeByteOff o 104 (fromIntegral ((w2 `unsafeShiftR` 2) .&. 31) + base)
          pokeByteOff o 108 (fromIntegral ((w2 `unsafeShiftR` 7) .&. 31) + base)
          pokeByteOff o 112 (fromIntegral ((w2 `unsafeShiftR` 12) .&. 31) + base)
          pokeByteOff o 116 (fromIntegral ((w2 `unsafeShiftR` 17) .&. 31) + base)
          pokeByteOff o 120 (fromIntegral ((w2 `unsafeShiftR` 22) .&. 31) + base)
          pokeByteOff o 124 (fromIntegral ((w2 `unsafeShiftR` 27) .&. 31) + base)
          pokeByteOff o 128 (fromIntegral ((w2 `unsafeShiftR` 32) .&. 31) + base)
          pokeByteOff o 132 (fromIntegral ((w2 `unsafeShiftR` 37) .&. 31) + base)
          pokeByteOff o 136 (fromIntegral ((w2 `unsafeShiftR` 42) .&. 31) + base)
          pokeByteOff o 140 (fromIntegral ((w2 `unsafeShiftR` 47) .&. 31) + base)
          pokeByteOff o 144 (fromIntegral ((w2 `unsafeShiftR` 52) .&. 31) + base)
          pokeByteOff o 148 (fromIntegral ((w2 `unsafeShiftR` 57) .&. 31) + base)
          pokeByteOff o 152 (fromIntegral (((w2 `unsafeShiftR` 62) .|. (w3 `unsafeShiftL` 2)) .&. 31) + base)
          pokeByteOff o 156 (fromIntegral ((w3 `unsafeShiftR` 3) .&. 31) + base)
          pokeByteOff o 160 (fromIntegral ((w3 `unsafeShiftR` 8) .&. 31) + base)
          pokeByteOff o 164 (fromIntegral ((w3 `unsafeShiftR` 13) .&. 31) + base)
          pokeByteOff o 168 (fromIntegral ((w3 `unsafeShiftR` 18) .&. 31) + base)
          pokeByteOff o 172 (fromIntegral ((w3 `unsafeShiftR` 23) .&. 31) + base)
          pokeByteOff o 176 (fromIntegral ((w3 `unsafeShiftR` 28) .&. 31) + base)
          pokeByteOff o 180 (fromIntegral ((w3 `unsafeShiftR` 33) .&. 31) + base)
          pokeByteOff o 184 (fromIntegral ((w3 `unsafeShiftR` 38) .&. 31) + base)
          pokeByteOff o 188 (fromIntegral ((w3 `unsafeShiftR` 43) .&. 31) + base)
          pokeByteOff o 192 (fromIntegral ((w3 `unsafeShiftR` 48) .&. 31) + base)
          pokeByteOff o 196 (fromIntegral ((w3 `unsafeShiftR` 53) .&. 31) + base)
          pokeByteOff o 200 (fromIntegral ((w3 `unsafeShiftR` 58) .&. 31) + base)
          pokeByteOff o 204 (fromIntegral (((w3 `unsafeShiftR` 63) .|. (w4 `unsafeShiftL` 1)) .&. 31) + base)
          pokeByteOff o 208 (fromIntegral ((w4 `unsafeShiftR` 4) .&. 31) + base)
          pokeByteOff o 212 (fromIntegral ((w4 `unsafeShiftR` 9) .&. 31) + base)
          pokeByteOff o 216 (fromIntegral ((w4 `unsafeShiftR` 14) .&. 31) + base)
          pokeByteOff o 220 (fromIntegral ((w4 `unsafeShiftR` 19) .&. 31) + base)
          pokeByteOff o 224 (fromIntegral ((w4 `unsafeShiftR` 24) .&. 31) + base)
          pokeByteOff o 228 (fromIntegral ((w4 `unsafeShiftR` 29) .&. 31) + base)
          pokeByteOff o 232 (fromIntegral ((w4 `unsafeShiftR` 34) .&. 31) + base)
          pokeByteOff o 236 (fromIntegral ((w4 `unsafeShiftR` 39) .&. 31) + base)
          pokeByteOff o 240 (fromIntegral ((w4 `unsafeShiftR` 44) .&. 31) + base)
          pokeByteOff o 244 (fromIntegral ((w4 `unsafeShiftR` 49) .&. 31) + base)
          pokeByteOff o 248 (fromIntegral ((w4 `unsafeShiftR` 54) .&. 31) + base)
          pokeByteOff o 252 (fromIntegral ((w4 `unsafeShiftR` 59) .&. 31) + base)
          go (i `plusPtr` 40) (o `plusPtr` 256) (g + 64)

unpack6 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack6 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          w5 <- peekByteOff i 40 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 63) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 6) .&. 63) + base)
          pokeByteOff o 8 (fromIntegral ((w0 `unsafeShiftR` 12) .&. 63) + base)
          pokeByteOff o 12 (fromIntegral ((w0 `unsafeShiftR` 18) .&. 63) + base)
          pokeByteOff o 16 (fromIntegral ((w0 `unsafeShiftR` 24) .&. 63) + base)
          pokeByteOff o 20 (fromIntegral ((w0 `unsafeShiftR` 30) .&. 63) + base)
          pokeByteOff o 24 (fromIntegral ((w0 `unsafeShiftR` 36) .&. 63) + base)
          pokeByteOff o 28 (fromIntegral ((w0 `unsafeShiftR` 42) .&. 63) + base)
          pokeByteOff o 32 (fromIntegral ((w0 `unsafeShiftR` 48) .&. 63) + base)
          pokeByteOff o 36 (fromIntegral ((w0 `unsafeShiftR` 54) .&. 63) + base)
          pokeByteOff o 40 (fromIntegral (((w0 `unsafeShiftR` 60) .|. (w1 `unsafeShiftL` 4)) .&. 63) + base)
          pokeByteOff o 44 (fromIntegral ((w1 `unsafeShiftR` 2) .&. 63) + base)
          pokeByteOff o 48 (fromIntegral ((w1 `unsafeShiftR` 8) .&. 63) + base)
          pokeByteOff o 52 (fromIntegral ((w1 `unsafeShiftR` 14) .&. 63) + base)
          pokeByteOff o 56 (fromIntegral ((w1 `unsafeShiftR` 20) .&. 63) + base)
          pokeByteOff o 60 (fromIntegral ((w1 `unsafeShiftR` 26) .&. 63) + base)
          pokeByteOff o 64 (fromIntegral ((w1 `unsafeShiftR` 32) .&. 63) + base)
          pokeByteOff o 68 (fromIntegral ((w1 `unsafeShiftR` 38) .&. 63) + base)
          pokeByteOff o 72 (fromIntegral ((w1 `unsafeShiftR` 44) .&. 63) + base)
          pokeByteOff o 76 (fromIntegral ((w1 `unsafeShiftR` 50) .&. 63) + base)
          pokeByteOff o 80 (fromIntegral ((w1 `unsafeShiftR` 56) .&. 63) + base)
          pokeByteOff o 84 (fromIntegral (((w1 `unsafeShiftR` 62) .|. (w2 `unsafeShiftL` 2)) .&. 63) + base)
          pokeByteOff o 88 (fromIntegral ((w2 `unsafeShiftR` 4) .&. 63) + base)
          pokeByteOff o 92 (fromIntegral ((w2 `unsafeShiftR` 10) .&. 63) + base)
          pokeByteOff o 96 (fromIntegral ((w2 `unsafeShiftR` 16) .&. 63) + base)
          pokeByteOff o 100 (fromIntegral ((w2 `unsafeShiftR` 22) .&. 63) + base)
          pokeByteOff o 104 (fromIntegral ((w2 `unsafeShiftR` 28) .&. 63) + base)
          pokeByteOff o 108 (fromIntegral ((w2 `unsafeShiftR` 34) .&. 63) + base)
          pokeByteOff o 112 (fromIntegral ((w2 `unsafeShiftR` 40) .&. 63) + base)
          pokeByteOff o 116 (fromIntegral ((w2 `unsafeShiftR` 46) .&. 63) + base)
          pokeByteOff o 120 (fromIntegral ((w2 `unsafeShiftR` 52) .&. 63) + base)
          pokeByteOff o 124 (fromIntegral ((w2 `unsafeShiftR` 58) .&. 63) + base)
          pokeByteOff o 128 (fromIntegral (w3 .&. 63) + base)
          pokeByteOff o 132 (fromIntegral ((w3 `unsafeShiftR` 6) .&. 63) + base)
          pokeByteOff o 136 (fromIntegral ((w3 `unsafeShiftR` 12) .&. 63) + base)
          pokeByteOff o 140 (fromIntegral ((w3 `unsafeShiftR` 18) .&. 63) + base)
          pokeByteOff o 144 (fromIntegral ((w3 `unsafeShiftR` 24) .&. 63) + base)
          pokeByteOff o 148 (fromIntegral ((w3 `unsafeShiftR` 30) .&. 63) + base)
          pokeByteOff o 152 (fromIntegral ((w3 `unsafeShiftR` 36) .&. 63) + base)
          pokeByteOff o 156 (fromIntegral ((w3 `unsafeShiftR` 42) .&. 63) + base)
          pokeByteOff o 160 (fromIntegral ((w3 `unsafeShiftR` 48) .&. 63) + base)
          pokeByteOff o 164 (fromIntegral ((w3 `unsafeShiftR` 54) .&. 63) + base)
          pokeByteOff o 168 (fromIntegral (((w3 `unsafeShiftR` 60) .|. (w4 `unsafeShiftL` 4)) .&. 63) + base)
          pokeByteOff o 172 (fromIntegral ((w4 `unsafeShiftR` 2) .&. 63) + base)
          pokeByteOff o 176 (fromIntegral ((w4 `unsafeShiftR` 8) .&. 63) + base)
          pokeByteOff o 180 (fromIntegral ((w4 `unsafeShiftR` 14) .&. 63) + base)
          pokeByteOff o 184 (fromIntegral ((w4 `unsafeShiftR` 20) .&. 63) + base)
          pokeByteOff o 188 (fromIntegral ((w4 `unsafeShiftR` 26) .&. 63) + base)
          pokeByteOff o 192 (fromIntegral ((w4 `unsafeShiftR` 32) .&. 63) + base)
          pokeByteOff o 196 (fromIntegral ((w4 `unsafeShiftR` 38) .&. 63) + base)
          pokeByteOff o 200 (fromIntegral ((w4 `unsafeShiftR` 44) .&. 63) + base)
          pokeByteOff o 204 (fromIntegral ((w4 `unsafeShiftR` 50) .&. 63) + base)
          pokeByteOff o 208 (fromIntegral ((w4 `unsafeShiftR` 56) .&. 63) + base)
          pokeByteOff o 212 (fromIntegral (((w4 `unsafeShiftR` 62) .|. (w5 `unsafeShiftL` 2)) .&. 63) + base)
          pokeByteOff o 216 (fromIntegral ((w5 `unsafeShiftR` 4) .&. 63) + base)
          pokeByteOff o 220 (fromIntegral ((w5 `unsafeShiftR` 10) .&. 63) + base)
          pokeByteOff o 224 (fromIntegral ((w5 `unsafeShiftR` 16) .&. 63) + base)
          pokeByteOff o 228 (fromIntegral ((w5 `unsafeShiftR` 22) .&. 63) + base)
          pokeByteOff o 232 (fromIntegral ((w5 `unsafeShiftR` 28) .&. 63) + base)
          pokeByteOff o 236 (fromIntegral ((w5 `unsafeShiftR` 34) .&. 63) + base)
          pokeByteOff o 240 (fromIntegral ((w5 `unsafeShiftR` 40) .&. 63) + base)
          pokeByteOff o 244 (fromIntegral ((w5 `unsafeShiftR` 46) .&. 63) + base)
          pokeByteOff o 248 (fromIntegral ((w5 `unsafeShiftR` 52) .&. 63) + base)
          pokeByteOff o 252 (fromIntegral ((w5 `unsafeShiftR` 58) .&. 63) + base)
          go (i `plusPtr` 48) (o `plusPtr` 256) (g + 64)

unpack7 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack7 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          w5 <- peekByteOff i 40 :: IO Word64
          w6 <- peekByteOff i 48 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 127) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 7) .&. 127) + base)
          pokeByteOff o 8 (fromIntegral ((w0 `unsafeShiftR` 14) .&. 127) + base)
          pokeByteOff o 12 (fromIntegral ((w0 `unsafeShiftR` 21) .&. 127) + base)
          pokeByteOff o 16 (fromIntegral ((w0 `unsafeShiftR` 28) .&. 127) + base)
          pokeByteOff o 20 (fromIntegral ((w0 `unsafeShiftR` 35) .&. 127) + base)
          pokeByteOff o 24 (fromIntegral ((w0 `unsafeShiftR` 42) .&. 127) + base)
          pokeByteOff o 28 (fromIntegral ((w0 `unsafeShiftR` 49) .&. 127) + base)
          pokeByteOff o 32 (fromIntegral ((w0 `unsafeShiftR` 56) .&. 127) + base)
          pokeByteOff o 36 (fromIntegral (((w0 `unsafeShiftR` 63) .|. (w1 `unsafeShiftL` 1)) .&. 127) + base)
          pokeByteOff o 40 (fromIntegral ((w1 `unsafeShiftR` 6) .&. 127) + base)
          pokeByteOff o 44 (fromIntegral ((w1 `unsafeShiftR` 13) .&. 127) + base)
          pokeByteOff o 48 (fromIntegral ((w1 `unsafeShiftR` 20) .&. 127) + base)
          pokeByteOff o 52 (fromIntegral ((w1 `unsafeShiftR` 27) .&. 127) + base)
          pokeByteOff o 56 (fromIntegral ((w1 `unsafeShiftR` 34) .&. 127) + base)
          pokeByteOff o 60 (fromIntegral ((w1 `unsafeShiftR` 41) .&. 127) + base)
          pokeByteOff o 64 (fromIntegral ((w1 `unsafeShiftR` 48) .&. 127) + base)
          pokeByteOff o 68 (fromIntegral ((w1 `unsafeShiftR` 55) .&. 127) + base)
          pokeByteOff o 72 (fromIntegral (((w1 `unsafeShiftR` 62) .|. (w2 `unsafeShiftL` 2)) .&. 127) + base)
          pokeByteOff o 76 (fromIntegral ((w2 `unsafeShiftR` 5) .&. 127) + base)
          pokeByteOff o 80 (fromIntegral ((w2 `unsafeShiftR` 12) .&. 127) + base)
          pokeByteOff o 84 (fromIntegral ((w2 `unsafeShiftR` 19) .&. 127) + base)
          pokeByteOff o 88 (fromIntegral ((w2 `unsafeShiftR` 26) .&. 127) + base)
          pokeByteOff o 92 (fromIntegral ((w2 `unsafeShiftR` 33) .&. 127) + base)
          pokeByteOff o 96 (fromIntegral ((w2 `unsafeShiftR` 40) .&. 127) + base)
          pokeByteOff o 100 (fromIntegral ((w2 `unsafeShiftR` 47) .&. 127) + base)
          pokeByteOff o 104 (fromIntegral ((w2 `unsafeShiftR` 54) .&. 127) + base)
          pokeByteOff o 108 (fromIntegral (((w2 `unsafeShiftR` 61) .|. (w3 `unsafeShiftL` 3)) .&. 127) + base)
          pokeByteOff o 112 (fromIntegral ((w3 `unsafeShiftR` 4) .&. 127) + base)
          pokeByteOff o 116 (fromIntegral ((w3 `unsafeShiftR` 11) .&. 127) + base)
          pokeByteOff o 120 (fromIntegral ((w3 `unsafeShiftR` 18) .&. 127) + base)
          pokeByteOff o 124 (fromIntegral ((w3 `unsafeShiftR` 25) .&. 127) + base)
          pokeByteOff o 128 (fromIntegral ((w3 `unsafeShiftR` 32) .&. 127) + base)
          pokeByteOff o 132 (fromIntegral ((w3 `unsafeShiftR` 39) .&. 127) + base)
          pokeByteOff o 136 (fromIntegral ((w3 `unsafeShiftR` 46) .&. 127) + base)
          pokeByteOff o 140 (fromIntegral ((w3 `unsafeShiftR` 53) .&. 127) + base)
          pokeByteOff o 144 (fromIntegral (((w3 `unsafeShiftR` 60) .|. (w4 `unsafeShiftL` 4)) .&. 127) + base)
          pokeByteOff o 148 (fromIntegral ((w4 `unsafeShiftR` 3) .&. 127) + base)
          pokeByteOff o 152 (fromIntegral ((w4 `unsafeShiftR` 10) .&. 127) + base)
          pokeByteOff o 156 (fromIntegral ((w4 `unsafeShiftR` 17) .&. 127) + base)
          pokeByteOff o 160 (fromIntegral ((w4 `unsafeShiftR` 24) .&. 127) + base)
          pokeByteOff o 164 (fromIntegral ((w4 `unsafeShiftR` 31) .&. 127) + base)
          pokeByteOff o 168 (fromIntegral ((w4 `unsafeShiftR` 38) .&. 127) + base)
          pokeByteOff o 172 (fromIntegral ((w4 `unsafeShiftR` 45) .&. 127) + base)
          pokeByteOff o 176 (fromIntegral ((w4 `unsafeShiftR` 52) .&. 127) + base)
          pokeByteOff o 180 (fromIntegral (((w4 `unsafeShiftR` 59) .|. (w5 `unsafeShiftL` 5)) .&. 127) + base)
          pokeByteOff o 184 (fromIntegral ((w5 `unsafeShiftR` 2) .&. 127) + base)
          pokeByteOff o 188 (fromIntegral ((w5 `unsafeShiftR` 9) .&. 127) + base)
          pokeByteOff o 192 (fromIntegral ((w5 `unsafeShiftR` 16) .&. 127) + base)
          pokeByteOff o 196 (fromIntegral ((w5 `unsafeShiftR` 23) .&. 127) + base)
          pokeByteOff o 200 (fromIntegral ((w5 `unsafeShiftR` 30) .&. 127) + base)
          pokeByteOff o 204 (fromIntegral ((w5 `unsafeShiftR` 37) .&. 127) + base)
          pokeByteOff o 208 (fromIntegral ((w5 `unsafeShiftR` 44) .&. 127) + base)
          pokeByteOff o 212 (fromIntegral ((w5 `unsafeShiftR` 51) .&. 127) + base)
          pokeByteOff o 216 (fromIntegral (((w5 `unsafeShiftR` 58) .|. (w6 `unsafeShiftL` 6)) .&. 127) + base)
          pokeByteOff o 220 (fromIntegral ((w6 `unsafeShiftR` 1) .&. 127) + base)
          pokeByteOff o 224 (fromIntegral ((w6 `unsafeShiftR` 8) .&. 127) + base)
          pokeByteOff o 228 (fromIntegral ((w6 `unsafeShiftR` 15) .&. 127) + base)
          pokeByteOff o 232 (fromIntegral ((w6 `unsafeShiftR` 22) .&. 127) + base)
          pokeByteOff o 236 (fromIntegral ((w6 `unsafeShiftR` 29) .&. 127) + base)
          pokeByteOff o 240 (fromIntegral ((w6 `unsafeShiftR` 36) .&. 127) + base)
          pokeByteOff o 244 (fromIntegral ((w6 `unsafeShiftR` 43) .&. 127) + base)
          pokeByteOff o 248 (fromIntegral ((w6 `unsafeShiftR` 50) .&. 127) + base)
          pokeByteOff o 252 (fromIntegral ((w6 `unsafeShiftR` 57) .&. 127) + base)
          go (i `plusPtr` 56) (o `plusPtr` 256) (g + 64)

unpack8 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack8 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          v0 <- peekByteOff i 0 :: IO Word8
          pokeByteOff o 0 (fromIntegral v0 + base)
          v1 <- peekByteOff i 1 :: IO Word8
          pokeByteOff o 4 (fromIntegral v1 + base)
          v2 <- peekByteOff i 2 :: IO Word8
          pokeByteOff o 8 (fromIntegral v2 + base)
          v3 <- peekByteOff i 3 :: IO Word8
          pokeByteOff o 12 (fromIntegral v3 + base)
          v4 <- peekByteOff i 4 :: IO Word8
          pokeByteOff o 16 (fromIntegral v4 + base)
          v5 <- peekByteOff i 5 :: IO Word8
          pokeByteOff o 20 (fromIntegral v5 + base)
          v6 <- peekByteOff i 6 :: IO Word8
          pokeByteOff o 24 (fromIntegral v6 + base)
          v7 <- peekByteOff i 7 :: IO Word8
          pokeByteOff o 28 (fromIntegral v7 + base)
          v8 <- peekByteOff i 8 :: IO Word8
          pokeByteOff o 32 (fromIntegral v8 + base)
          v9 <- peekByteOff i 9 :: IO Word8
          pokeByteOff o 36 (fromIntegral v9 + base)
          v10 <- peekByteOff i 10 :: IO Word8
          pokeByteOff o 40 (fromIntegral v10 + base)
          v11 <- peekByteOff i 11 :: IO Word8
          pokeByteOff o 44 (fromIntegral v11 + base)
          v12 <- peekByteOff i 12 :: IO Word8
          pokeByteOff o 48 (fromIntegral v12 + base)
          v13 <- peekByteOff i 13 :: IO Word8
          pokeByteOff o 52 (fromIntegral v13 + base)
          v14 <- peekByteOff i 14 :: IO Word8
          pokeByteOff o 56 (fromIntegral v14 + base)
          v15 <- peekByteOff i 15 :: IO Word8
          pokeByteOff o 60 (fromIntegral v15 + base)
          v16 <- peekByteOff i 16 :: IO Word8
          pokeByteOff o 64 (fromIntegral v16 + base)
          v17 <- peekByteOff i 17 :: IO Word8
          pokeByteOff o 68 (fromIntegral v17 + base)
          v18 <- peekByteOff i 18 :: IO Word8
          pokeByteOff o 72 (fromIntegral v18 + base)
          v19 <- peekByteOff i 19 :: IO Word8
          pokeByteOff o 76 (fromIntegral v19 + base)
          v20 <- peekByteOff i 20 :: IO Word8
          pokeByteOff o 80 (fromIntegral v20 + base)
          v21 <- peekByteOff i 21 :: IO Word8
          pokeByteOff o 84 (fromIntegral v21 + base)
          v22 <- peekByteOff i 22 :: IO Word8
          pokeByteOff o 88 (fromIntegral v22 + base)
          v23 <- peekByteOff i 23 :: IO Word8
          pokeByteOff o 92 (fromIntegral v23 + base)
          v24 <- peekByteOff i 24 :: IO Word8
          pokeByteOff o 96 (fromIntegral v24 + base)
          v25 <- peekByteOff i 25 :: IO Word8
          pokeByteOff o 100 (fromIntegral v25 + base)
          v26 <- peekByteOff i 26 :: IO Word8
          pokeByteOff o 104 (fromIntegral v26 + base)
          v27 <- peekByteOff i 27 :: IO Word8
          pokeByteOff o 108 (fromIntegral v27 + base)
          v28 <- peekByteOff i 28 :: IO Word8
          pokeByteOff o 112 (fromIntegral v28 + base)
          v29 <- peekByteOff i 29 :: IO Word8
          pokeByteOff o 116 (fromIntegral v29 + base)
          v30 <- peekByteOff i 30 :: IO Word8
          pokeByteOff o 120 (fromIntegral v30 + base)
          v31 <- peekByteOff i 31 :: IO Word8
          pokeByteOff o 124 (fromIntegral v31 + base)
          v32 <- peekByteOff i 32 :: IO Word8
          pokeByteOff o 128 (fromIntegral v32 + base)
          v33 <- peekByteOff i 33 :: IO Word8
          pokeByteOff o 132 (fromIntegral v33 + base)
          v34 <- peekByteOff i 34 :: IO Word8
          pokeByteOff o 136 (fromIntegral v34 + base)
          v35 <- peekByteOff i 35 :: IO Word8
          pokeByteOff o 140 (fromIntegral v35 + base)
          v36 <- peekByteOff i 36 :: IO Word8
          pokeByteOff o 144 (fromIntegral v36 + base)
          v37 <- peekByteOff i 37 :: IO Word8
          pokeByteOff o 148 (fromIntegral v37 + base)
          v38 <- peekByteOff i 38 :: IO Word8
          pokeByteOff o 152 (fromIntegral v38 + base)
          v39 <- peekByteOff i 39 :: IO Word8
          pokeByteOff o 156 (fromIntegral v39 + base)
          v40 <- peekByteOff i 40 :: IO Word8
          pokeByteOff o 160 (fromIntegral v40 + base)
          v41 <- peekByteOff i 41 :: IO Word8
          pokeByteOff o 164 (fromIntegral v41 + base)
          v42 <- peekByteOff i 42 :: IO Word8
          pokeByteOff o 168 (fromIntegral v42 + base)
          v43 <- peekByteOff i 43 :: IO Word8
          pokeByteOff o 172 (fromIntegral v43 + base)
          v44 <- peekByteOff i 44 :: IO Word8
          pokeByteOff o 176 (fromIntegral v44 + base)
          v45 <- peekByteOff i 45 :: IO Word8
          pokeByteOff o 180 (fromIntegral v45 + base)
          v46 <- peekByteOff i 46 :: IO Word8
          pokeByteOff o 184 (fromIntegral v46 + base)
          v47 <- peekByteOff i 47 :: IO Word8
          pokeByteOff o 188 (fromIntegral v47 + base)
          v48 <- peekByteOff i 48 :: IO Word8
          pokeByteOff o 192 (fromIntegral v48 + base)
          v49 <- peekByteOff i 49 :: IO Word8
          pokeByteOff o 196 (fromIntegral v49 + base)
          v50 <- peekByteOff i 50 :: IO Word8
          pokeByteOff o 200 (fromIntegral v50 + base)
          v51 <- peekByteOff i 51 :: IO Word8
          pokeByteOff o 204 (fromIntegral v51 + base)
          v52 <- peekByteOff i 52 :: IO Word8
          pokeByteOff o 208 (fromIntegral v52 + base)
          v53 <- peekByteOff i 53 :: IO Word8
          pokeByteOff o 212 (fromIntegral v53 + base)
          v54 <- peekByteOff i 54 :: IO Word8
          pokeByteOff o 216 (fromIntegral v54 + base)
          v55 <- peekByteOff i 55 :: IO Word8
          pokeByteOff o 220 (fromIntegral v55 + base)
          v56 <- peekByteOff i 56 :: IO Word8
          pokeByteOff o 224 (fromIntegral v56 + base)
          v57 <- peekByteOff i 57 :: IO Word8
          pokeByteOff o 228 (fromIntegral v57 + base)
          v58 <- peekByteOff i 58 :: IO Word8
          pokeByteOff o 232 (fromIntegral v58 + base)
          v59 <- peekByteOff i 59 :: IO Word8
          pokeByteOff o 236 (fromIntegral v59 + base)
          v60 <- peekByteOff i 60 :: IO Word8
          pokeByteOff o 240 (fromIntegral v60 + base)
          v61 <- peekByteOff i 61 :: IO Word8
          pokeByteOff o 244 (fromIntegral v61 + base)
          v62 <- peekByteOff i 62 :: IO Word8
          pokeByteOff o 248 (fromIntegral v62 + base)
          v63 <- peekByteOff i 63 :: IO Word8
          pokeByteOff o 252 (fromIntegral v63 + base)
          go (i `plusPtr` 64) (o `plusPtr` 256) (g + 64)

unpack9 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack9 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          w5 <- peekByteOff i 40 :: IO Word64
          w6 <- peekByteOff i 48 :: IO Word64
          w7 <- peekByteOff i 56 :: IO Word64
          w8 <- peekByteOff i 64 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 511) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 9) .&. 511) + base)
          pokeByteOff o 8 (fromIntegral ((w0 `unsafeShiftR` 18) .&. 511) + base)
          pokeByteOff o 12 (fromIntegral ((w0 `unsafeShiftR` 27) .&. 511) + base)
          pokeByteOff o 16 (fromIntegral ((w0 `unsafeShiftR` 36) .&. 511) + base)
          pokeByteOff o 20 (fromIntegral ((w0 `unsafeShiftR` 45) .&. 511) + base)
          pokeByteOff o 24 (fromIntegral ((w0 `unsafeShiftR` 54) .&. 511) + base)
          pokeByteOff o 28 (fromIntegral (((w0 `unsafeShiftR` 63) .|. (w1 `unsafeShiftL` 1)) .&. 511) + base)
          pokeByteOff o 32 (fromIntegral ((w1 `unsafeShiftR` 8) .&. 511) + base)
          pokeByteOff o 36 (fromIntegral ((w1 `unsafeShiftR` 17) .&. 511) + base)
          pokeByteOff o 40 (fromIntegral ((w1 `unsafeShiftR` 26) .&. 511) + base)
          pokeByteOff o 44 (fromIntegral ((w1 `unsafeShiftR` 35) .&. 511) + base)
          pokeByteOff o 48 (fromIntegral ((w1 `unsafeShiftR` 44) .&. 511) + base)
          pokeByteOff o 52 (fromIntegral ((w1 `unsafeShiftR` 53) .&. 511) + base)
          pokeByteOff o 56 (fromIntegral (((w1 `unsafeShiftR` 62) .|. (w2 `unsafeShiftL` 2)) .&. 511) + base)
          pokeByteOff o 60 (fromIntegral ((w2 `unsafeShiftR` 7) .&. 511) + base)
          pokeByteOff o 64 (fromIntegral ((w2 `unsafeShiftR` 16) .&. 511) + base)
          pokeByteOff o 68 (fromIntegral ((w2 `unsafeShiftR` 25) .&. 511) + base)
          pokeByteOff o 72 (fromIntegral ((w2 `unsafeShiftR` 34) .&. 511) + base)
          pokeByteOff o 76 (fromIntegral ((w2 `unsafeShiftR` 43) .&. 511) + base)
          pokeByteOff o 80 (fromIntegral ((w2 `unsafeShiftR` 52) .&. 511) + base)
          pokeByteOff o 84 (fromIntegral (((w2 `unsafeShiftR` 61) .|. (w3 `unsafeShiftL` 3)) .&. 511) + base)
          pokeByteOff o 88 (fromIntegral ((w3 `unsafeShiftR` 6) .&. 511) + base)
          pokeByteOff o 92 (fromIntegral ((w3 `unsafeShiftR` 15) .&. 511) + base)
          pokeByteOff o 96 (fromIntegral ((w3 `unsafeShiftR` 24) .&. 511) + base)
          pokeByteOff o 100 (fromIntegral ((w3 `unsafeShiftR` 33) .&. 511) + base)
          pokeByteOff o 104 (fromIntegral ((w3 `unsafeShiftR` 42) .&. 511) + base)
          pokeByteOff o 108 (fromIntegral ((w3 `unsafeShiftR` 51) .&. 511) + base)
          pokeByteOff o 112 (fromIntegral (((w3 `unsafeShiftR` 60) .|. (w4 `unsafeShiftL` 4)) .&. 511) + base)
          pokeByteOff o 116 (fromIntegral ((w4 `unsafeShiftR` 5) .&. 511) + base)
          pokeByteOff o 120 (fromIntegral ((w4 `unsafeShiftR` 14) .&. 511) + base)
          pokeByteOff o 124 (fromIntegral ((w4 `unsafeShiftR` 23) .&. 511) + base)
          pokeByteOff o 128 (fromIntegral ((w4 `unsafeShiftR` 32) .&. 511) + base)
          pokeByteOff o 132 (fromIntegral ((w4 `unsafeShiftR` 41) .&. 511) + base)
          pokeByteOff o 136 (fromIntegral ((w4 `unsafeShiftR` 50) .&. 511) + base)
          pokeByteOff o 140 (fromIntegral (((w4 `unsafeShiftR` 59) .|. (w5 `unsafeShiftL` 5)) .&. 511) + base)
          pokeByteOff o 144 (fromIntegral ((w5 `unsafeShiftR` 4) .&. 511) + base)
          pokeByteOff o 148 (fromIntegral ((w5 `unsafeShiftR` 13) .&. 511) + base)
          pokeByteOff o 152 (fromIntegral ((w5 `unsafeShiftR` 22) .&. 511) + base)
          pokeByteOff o 156 (fromIntegral ((w5 `unsafeShiftR` 31) .&. 511) + base)
          pokeByteOff o 160 (fromIntegral ((w5 `unsafeShiftR` 40) .&. 511) + base)
          pokeByteOff o 164 (fromIntegral ((w5 `unsafeShiftR` 49) .&. 511) + base)
          pokeByteOff o 168 (fromIntegral (((w5 `unsafeShiftR` 58) .|. (w6 `unsafeShiftL` 6)) .&. 511) + base)
          pokeByteOff o 172 (fromIntegral ((w6 `unsafeShiftR` 3) .&. 511) + base)
          pokeByteOff o 176 (fromIntegral ((w6 `unsafeShiftR` 12) .&. 511) + base)
          pokeByteOff o 180 (fromIntegral ((w6 `unsafeShiftR` 21) .&. 511) + base)
          pokeByteOff o 184 (fromIntegral ((w6 `unsafeShiftR` 30) .&. 511) + base)
          pokeByteOff o 188 (fromIntegral ((w6 `unsafeShiftR` 39) .&. 511) + base)
          pokeByteOff o 192 (fromIntegral ((w6 `unsafeShiftR` 48) .&. 511) + base)
          pokeByteOff o 196 (fromIntegral (((w6 `unsafeShiftR` 57) .|. (w7 `unsafeShiftL` 7)) .&. 511) + base)
          pokeByteOff o 200 (fromIntegral ((w7 `unsafeShiftR` 2) .&. 511) + base)
          pokeByteOff o 204 (fromIntegral ((w7 `unsafeShiftR` 11) .&. 511) + base)
          pokeByteOff o 208 (fromIntegral ((w7 `unsafeShiftR` 20) .&. 511) + base)
          pokeByteOff o 212 (fromIntegral ((w7 `unsafeShiftR` 29) .&. 511) + base)
          pokeByteOff o 216 (fromIntegral ((w7 `unsafeShiftR` 38) .&. 511) + base)
          pokeByteOff o 220 (fromIntegral ((w7 `unsafeShiftR` 47) .&. 511) + base)
          pokeByteOff o 224 (fromIntegral (((w7 `unsafeShiftR` 56) .|. (w8 `unsafeShiftL` 8)) .&. 511) + base)
          pokeByteOff o 228 (fromIntegral ((w8 `unsafeShiftR` 1) .&. 511) + base)
          pokeByteOff o 232 (fromIntegral ((w8 `unsafeShiftR` 10) .&. 511) + base)
          pokeByteOff o 236 (fromIntegral ((w8 `unsafeShiftR` 19) .&. 511) + base)
          pokeByteOff o 240 (fromIntegral ((w8 `unsafeShiftR` 28) .&. 511) + base)
          pokeByteOff o 244 (fromIntegral ((w8 `unsafeShiftR` 37) .&. 511) + base)
          pokeByteOff o 248 (fromIntegral ((w8 `unsafeShiftR` 46) .&. 511) + base)
          pokeByteOff o 252 (fromIntegral ((w8 `unsafeShiftR` 55) .&. 511) + base)
          go (i `plusPtr` 72) (o `plusPtr` 256) (g + 64)

unpack10 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack10 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          w5 <- peekByteOff i 40 :: IO Word64
          w6 <- peekByteOff i 48 :: IO Word64
          w7 <- peekByteOff i 56 :: IO Word64
          w8 <- peekByteOff i 64 :: IO Word64
          w9 <- peekByteOff i 72 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 1023) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 10) .&. 1023) + base)
          pokeByteOff o 8 (fromIntegral ((w0 `unsafeShiftR` 20) .&. 1023) + base)
          pokeByteOff o 12 (fromIntegral ((w0 `unsafeShiftR` 30) .&. 1023) + base)
          pokeByteOff o 16 (fromIntegral ((w0 `unsafeShiftR` 40) .&. 1023) + base)
          pokeByteOff o 20 (fromIntegral ((w0 `unsafeShiftR` 50) .&. 1023) + base)
          pokeByteOff o 24 (fromIntegral (((w0 `unsafeShiftR` 60) .|. (w1 `unsafeShiftL` 4)) .&. 1023) + base)
          pokeByteOff o 28 (fromIntegral ((w1 `unsafeShiftR` 6) .&. 1023) + base)
          pokeByteOff o 32 (fromIntegral ((w1 `unsafeShiftR` 16) .&. 1023) + base)
          pokeByteOff o 36 (fromIntegral ((w1 `unsafeShiftR` 26) .&. 1023) + base)
          pokeByteOff o 40 (fromIntegral ((w1 `unsafeShiftR` 36) .&. 1023) + base)
          pokeByteOff o 44 (fromIntegral ((w1 `unsafeShiftR` 46) .&. 1023) + base)
          pokeByteOff o 48 (fromIntegral (((w1 `unsafeShiftR` 56) .|. (w2 `unsafeShiftL` 8)) .&. 1023) + base)
          pokeByteOff o 52 (fromIntegral ((w2 `unsafeShiftR` 2) .&. 1023) + base)
          pokeByteOff o 56 (fromIntegral ((w2 `unsafeShiftR` 12) .&. 1023) + base)
          pokeByteOff o 60 (fromIntegral ((w2 `unsafeShiftR` 22) .&. 1023) + base)
          pokeByteOff o 64 (fromIntegral ((w2 `unsafeShiftR` 32) .&. 1023) + base)
          pokeByteOff o 68 (fromIntegral ((w2 `unsafeShiftR` 42) .&. 1023) + base)
          pokeByteOff o 72 (fromIntegral ((w2 `unsafeShiftR` 52) .&. 1023) + base)
          pokeByteOff o 76 (fromIntegral (((w2 `unsafeShiftR` 62) .|. (w3 `unsafeShiftL` 2)) .&. 1023) + base)
          pokeByteOff o 80 (fromIntegral ((w3 `unsafeShiftR` 8) .&. 1023) + base)
          pokeByteOff o 84 (fromIntegral ((w3 `unsafeShiftR` 18) .&. 1023) + base)
          pokeByteOff o 88 (fromIntegral ((w3 `unsafeShiftR` 28) .&. 1023) + base)
          pokeByteOff o 92 (fromIntegral ((w3 `unsafeShiftR` 38) .&. 1023) + base)
          pokeByteOff o 96 (fromIntegral ((w3 `unsafeShiftR` 48) .&. 1023) + base)
          pokeByteOff o 100 (fromIntegral (((w3 `unsafeShiftR` 58) .|. (w4 `unsafeShiftL` 6)) .&. 1023) + base)
          pokeByteOff o 104 (fromIntegral ((w4 `unsafeShiftR` 4) .&. 1023) + base)
          pokeByteOff o 108 (fromIntegral ((w4 `unsafeShiftR` 14) .&. 1023) + base)
          pokeByteOff o 112 (fromIntegral ((w4 `unsafeShiftR` 24) .&. 1023) + base)
          pokeByteOff o 116 (fromIntegral ((w4 `unsafeShiftR` 34) .&. 1023) + base)
          pokeByteOff o 120 (fromIntegral ((w4 `unsafeShiftR` 44) .&. 1023) + base)
          pokeByteOff o 124 (fromIntegral ((w4 `unsafeShiftR` 54) .&. 1023) + base)
          pokeByteOff o 128 (fromIntegral (w5 .&. 1023) + base)
          pokeByteOff o 132 (fromIntegral ((w5 `unsafeShiftR` 10) .&. 1023) + base)
          pokeByteOff o 136 (fromIntegral ((w5 `unsafeShiftR` 20) .&. 1023) + base)
          pokeByteOff o 140 (fromIntegral ((w5 `unsafeShiftR` 30) .&. 1023) + base)
          pokeByteOff o 144 (fromIntegral ((w5 `unsafeShiftR` 40) .&. 1023) + base)
          pokeByteOff o 148 (fromIntegral ((w5 `unsafeShiftR` 50) .&. 1023) + base)
          pokeByteOff o 152 (fromIntegral (((w5 `unsafeShiftR` 60) .|. (w6 `unsafeShiftL` 4)) .&. 1023) + base)
          pokeByteOff o 156 (fromIntegral ((w6 `unsafeShiftR` 6) .&. 1023) + base)
          pokeByteOff o 160 (fromIntegral ((w6 `unsafeShiftR` 16) .&. 1023) + base)
          pokeByteOff o 164 (fromIntegral ((w6 `unsafeShiftR` 26) .&. 1023) + base)
          pokeByteOff o 168 (fromIntegral ((w6 `unsafeShiftR` 36) .&. 1023) + base)
          pokeByteOff o 172 (fromIntegral ((w6 `unsafeShiftR` 46) .&. 1023) + base)
          pokeByteOff o 176 (fromIntegral (((w6 `unsafeShiftR` 56) .|. (w7 `unsafeShiftL` 8)) .&. 1023) + base)
          pokeByteOff o 180 (fromIntegral ((w7 `unsafeShiftR` 2) .&. 1023) + base)
          pokeByteOff o 184 (fromIntegral ((w7 `unsafeShiftR` 12) .&. 1023) + base)
          pokeByteOff o 188 (fromIntegral ((w7 `unsafeShiftR` 22) .&. 1023) + base)
          pokeByteOff o 192 (fromIntegral ((w7 `unsafeShiftR` 32) .&. 1023) + base)
          pokeByteOff o 196 (fromIntegral ((w7 `unsafeShiftR` 42) .&. 1023) + base)
          pokeByteOff o 200 (fromIntegral ((w7 `unsafeShiftR` 52) .&. 1023) + base)
          pokeByteOff o 204 (fromIntegral (((w7 `unsafeShiftR` 62) .|. (w8 `unsafeShiftL` 2)) .&. 1023) + base)
          pokeByteOff o 208 (fromIntegral ((w8 `unsafeShiftR` 8) .&. 1023) + base)
          pokeByteOff o 212 (fromIntegral ((w8 `unsafeShiftR` 18) .&. 1023) + base)
          pokeByteOff o 216 (fromIntegral ((w8 `unsafeShiftR` 28) .&. 1023) + base)
          pokeByteOff o 220 (fromIntegral ((w8 `unsafeShiftR` 38) .&. 1023) + base)
          pokeByteOff o 224 (fromIntegral ((w8 `unsafeShiftR` 48) .&. 1023) + base)
          pokeByteOff o 228 (fromIntegral (((w8 `unsafeShiftR` 58) .|. (w9 `unsafeShiftL` 6)) .&. 1023) + base)
          pokeByteOff o 232 (fromIntegral ((w9 `unsafeShiftR` 4) .&. 1023) + base)
          pokeByteOff o 236 (fromIntegral ((w9 `unsafeShiftR` 14) .&. 1023) + base)
          pokeByteOff o 240 (fromIntegral ((w9 `unsafeShiftR` 24) .&. 1023) + base)
          pokeByteOff o 244 (fromIntegral ((w9 `unsafeShiftR` 34) .&. 1023) + base)
          pokeByteOff o 248 (fromIntegral ((w9 `unsafeShiftR` 44) .&. 1023) + base)
          pokeByteOff o 252 (fromIntegral ((w9 `unsafeShiftR` 54) .&. 1023) + base)
          go (i `plusPtr` 80) (o `plusPtr` 256) (g + 64)

unpack11 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack11 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          w5 <- peekByteOff i 40 :: IO Word64
          w6 <- peekByteOff i 48 :: IO Word64
          w7 <- peekByteOff i 56 :: IO Word64
          w8 <- peekByteOff i 64 :: IO Word64
          w9 <- peekByteOff i 72 :: IO Word64
          w10 <- peekByteOff i 80 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 2047) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 11) .&. 2047) + base)
          pokeByteOff o 8 (fromIntegral ((w0 `unsafeShiftR` 22) .&. 2047) + base)
          pokeByteOff o 12 (fromIntegral ((w0 `unsafeShiftR` 33) .&. 2047) + base)
          pokeByteOff o 16 (fromIntegral ((w0 `unsafeShiftR` 44) .&. 2047) + base)
          pokeByteOff o 20 (fromIntegral (((w0 `unsafeShiftR` 55) .|. (w1 `unsafeShiftL` 9)) .&. 2047) + base)
          pokeByteOff o 24 (fromIntegral ((w1 `unsafeShiftR` 2) .&. 2047) + base)
          pokeByteOff o 28 (fromIntegral ((w1 `unsafeShiftR` 13) .&. 2047) + base)
          pokeByteOff o 32 (fromIntegral ((w1 `unsafeShiftR` 24) .&. 2047) + base)
          pokeByteOff o 36 (fromIntegral ((w1 `unsafeShiftR` 35) .&. 2047) + base)
          pokeByteOff o 40 (fromIntegral ((w1 `unsafeShiftR` 46) .&. 2047) + base)
          pokeByteOff o 44 (fromIntegral (((w1 `unsafeShiftR` 57) .|. (w2 `unsafeShiftL` 7)) .&. 2047) + base)
          pokeByteOff o 48 (fromIntegral ((w2 `unsafeShiftR` 4) .&. 2047) + base)
          pokeByteOff o 52 (fromIntegral ((w2 `unsafeShiftR` 15) .&. 2047) + base)
          pokeByteOff o 56 (fromIntegral ((w2 `unsafeShiftR` 26) .&. 2047) + base)
          pokeByteOff o 60 (fromIntegral ((w2 `unsafeShiftR` 37) .&. 2047) + base)
          pokeByteOff o 64 (fromIntegral ((w2 `unsafeShiftR` 48) .&. 2047) + base)
          pokeByteOff o 68 (fromIntegral (((w2 `unsafeShiftR` 59) .|. (w3 `unsafeShiftL` 5)) .&. 2047) + base)
          pokeByteOff o 72 (fromIntegral ((w3 `unsafeShiftR` 6) .&. 2047) + base)
          pokeByteOff o 76 (fromIntegral ((w3 `unsafeShiftR` 17) .&. 2047) + base)
          pokeByteOff o 80 (fromIntegral ((w3 `unsafeShiftR` 28) .&. 2047) + base)
          pokeByteOff o 84 (fromIntegral ((w3 `unsafeShiftR` 39) .&. 2047) + base)
          pokeByteOff o 88 (fromIntegral ((w3 `unsafeShiftR` 50) .&. 2047) + base)
          pokeByteOff o 92 (fromIntegral (((w3 `unsafeShiftR` 61) .|. (w4 `unsafeShiftL` 3)) .&. 2047) + base)
          pokeByteOff o 96 (fromIntegral ((w4 `unsafeShiftR` 8) .&. 2047) + base)
          pokeByteOff o 100 (fromIntegral ((w4 `unsafeShiftR` 19) .&. 2047) + base)
          pokeByteOff o 104 (fromIntegral ((w4 `unsafeShiftR` 30) .&. 2047) + base)
          pokeByteOff o 108 (fromIntegral ((w4 `unsafeShiftR` 41) .&. 2047) + base)
          pokeByteOff o 112 (fromIntegral ((w4 `unsafeShiftR` 52) .&. 2047) + base)
          pokeByteOff o 116 (fromIntegral (((w4 `unsafeShiftR` 63) .|. (w5 `unsafeShiftL` 1)) .&. 2047) + base)
          pokeByteOff o 120 (fromIntegral ((w5 `unsafeShiftR` 10) .&. 2047) + base)
          pokeByteOff o 124 (fromIntegral ((w5 `unsafeShiftR` 21) .&. 2047) + base)
          pokeByteOff o 128 (fromIntegral ((w5 `unsafeShiftR` 32) .&. 2047) + base)
          pokeByteOff o 132 (fromIntegral ((w5 `unsafeShiftR` 43) .&. 2047) + base)
          pokeByteOff o 136 (fromIntegral (((w5 `unsafeShiftR` 54) .|. (w6 `unsafeShiftL` 10)) .&. 2047) + base)
          pokeByteOff o 140 (fromIntegral ((w6 `unsafeShiftR` 1) .&. 2047) + base)
          pokeByteOff o 144 (fromIntegral ((w6 `unsafeShiftR` 12) .&. 2047) + base)
          pokeByteOff o 148 (fromIntegral ((w6 `unsafeShiftR` 23) .&. 2047) + base)
          pokeByteOff o 152 (fromIntegral ((w6 `unsafeShiftR` 34) .&. 2047) + base)
          pokeByteOff o 156 (fromIntegral ((w6 `unsafeShiftR` 45) .&. 2047) + base)
          pokeByteOff o 160 (fromIntegral (((w6 `unsafeShiftR` 56) .|. (w7 `unsafeShiftL` 8)) .&. 2047) + base)
          pokeByteOff o 164 (fromIntegral ((w7 `unsafeShiftR` 3) .&. 2047) + base)
          pokeByteOff o 168 (fromIntegral ((w7 `unsafeShiftR` 14) .&. 2047) + base)
          pokeByteOff o 172 (fromIntegral ((w7 `unsafeShiftR` 25) .&. 2047) + base)
          pokeByteOff o 176 (fromIntegral ((w7 `unsafeShiftR` 36) .&. 2047) + base)
          pokeByteOff o 180 (fromIntegral ((w7 `unsafeShiftR` 47) .&. 2047) + base)
          pokeByteOff o 184 (fromIntegral (((w7 `unsafeShiftR` 58) .|. (w8 `unsafeShiftL` 6)) .&. 2047) + base)
          pokeByteOff o 188 (fromIntegral ((w8 `unsafeShiftR` 5) .&. 2047) + base)
          pokeByteOff o 192 (fromIntegral ((w8 `unsafeShiftR` 16) .&. 2047) + base)
          pokeByteOff o 196 (fromIntegral ((w8 `unsafeShiftR` 27) .&. 2047) + base)
          pokeByteOff o 200 (fromIntegral ((w8 `unsafeShiftR` 38) .&. 2047) + base)
          pokeByteOff o 204 (fromIntegral ((w8 `unsafeShiftR` 49) .&. 2047) + base)
          pokeByteOff o 208 (fromIntegral (((w8 `unsafeShiftR` 60) .|. (w9 `unsafeShiftL` 4)) .&. 2047) + base)
          pokeByteOff o 212 (fromIntegral ((w9 `unsafeShiftR` 7) .&. 2047) + base)
          pokeByteOff o 216 (fromIntegral ((w9 `unsafeShiftR` 18) .&. 2047) + base)
          pokeByteOff o 220 (fromIntegral ((w9 `unsafeShiftR` 29) .&. 2047) + base)
          pokeByteOff o 224 (fromIntegral ((w9 `unsafeShiftR` 40) .&. 2047) + base)
          pokeByteOff o 228 (fromIntegral ((w9 `unsafeShiftR` 51) .&. 2047) + base)
          pokeByteOff o 232 (fromIntegral (((w9 `unsafeShiftR` 62) .|. (w10 `unsafeShiftL` 2)) .&. 2047) + base)
          pokeByteOff o 236 (fromIntegral ((w10 `unsafeShiftR` 9) .&. 2047) + base)
          pokeByteOff o 240 (fromIntegral ((w10 `unsafeShiftR` 20) .&. 2047) + base)
          pokeByteOff o 244 (fromIntegral ((w10 `unsafeShiftR` 31) .&. 2047) + base)
          pokeByteOff o 248 (fromIntegral ((w10 `unsafeShiftR` 42) .&. 2047) + base)
          pokeByteOff o 252 (fromIntegral ((w10 `unsafeShiftR` 53) .&. 2047) + base)
          go (i `plusPtr` 88) (o `plusPtr` 256) (g + 64)

unpack12 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack12 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          w5 <- peekByteOff i 40 :: IO Word64
          w6 <- peekByteOff i 48 :: IO Word64
          w7 <- peekByteOff i 56 :: IO Word64
          w8 <- peekByteOff i 64 :: IO Word64
          w9 <- peekByteOff i 72 :: IO Word64
          w10 <- peekByteOff i 80 :: IO Word64
          w11 <- peekByteOff i 88 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 4095) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 12) .&. 4095) + base)
          pokeByteOff o 8 (fromIntegral ((w0 `unsafeShiftR` 24) .&. 4095) + base)
          pokeByteOff o 12 (fromIntegral ((w0 `unsafeShiftR` 36) .&. 4095) + base)
          pokeByteOff o 16 (fromIntegral ((w0 `unsafeShiftR` 48) .&. 4095) + base)
          pokeByteOff o 20 (fromIntegral (((w0 `unsafeShiftR` 60) .|. (w1 `unsafeShiftL` 4)) .&. 4095) + base)
          pokeByteOff o 24 (fromIntegral ((w1 `unsafeShiftR` 8) .&. 4095) + base)
          pokeByteOff o 28 (fromIntegral ((w1 `unsafeShiftR` 20) .&. 4095) + base)
          pokeByteOff o 32 (fromIntegral ((w1 `unsafeShiftR` 32) .&. 4095) + base)
          pokeByteOff o 36 (fromIntegral ((w1 `unsafeShiftR` 44) .&. 4095) + base)
          pokeByteOff o 40 (fromIntegral (((w1 `unsafeShiftR` 56) .|. (w2 `unsafeShiftL` 8)) .&. 4095) + base)
          pokeByteOff o 44 (fromIntegral ((w2 `unsafeShiftR` 4) .&. 4095) + base)
          pokeByteOff o 48 (fromIntegral ((w2 `unsafeShiftR` 16) .&. 4095) + base)
          pokeByteOff o 52 (fromIntegral ((w2 `unsafeShiftR` 28) .&. 4095) + base)
          pokeByteOff o 56 (fromIntegral ((w2 `unsafeShiftR` 40) .&. 4095) + base)
          pokeByteOff o 60 (fromIntegral ((w2 `unsafeShiftR` 52) .&. 4095) + base)
          pokeByteOff o 64 (fromIntegral (w3 .&. 4095) + base)
          pokeByteOff o 68 (fromIntegral ((w3 `unsafeShiftR` 12) .&. 4095) + base)
          pokeByteOff o 72 (fromIntegral ((w3 `unsafeShiftR` 24) .&. 4095) + base)
          pokeByteOff o 76 (fromIntegral ((w3 `unsafeShiftR` 36) .&. 4095) + base)
          pokeByteOff o 80 (fromIntegral ((w3 `unsafeShiftR` 48) .&. 4095) + base)
          pokeByteOff o 84 (fromIntegral (((w3 `unsafeShiftR` 60) .|. (w4 `unsafeShiftL` 4)) .&. 4095) + base)
          pokeByteOff o 88 (fromIntegral ((w4 `unsafeShiftR` 8) .&. 4095) + base)
          pokeByteOff o 92 (fromIntegral ((w4 `unsafeShiftR` 20) .&. 4095) + base)
          pokeByteOff o 96 (fromIntegral ((w4 `unsafeShiftR` 32) .&. 4095) + base)
          pokeByteOff o 100 (fromIntegral ((w4 `unsafeShiftR` 44) .&. 4095) + base)
          pokeByteOff o 104 (fromIntegral (((w4 `unsafeShiftR` 56) .|. (w5 `unsafeShiftL` 8)) .&. 4095) + base)
          pokeByteOff o 108 (fromIntegral ((w5 `unsafeShiftR` 4) .&. 4095) + base)
          pokeByteOff o 112 (fromIntegral ((w5 `unsafeShiftR` 16) .&. 4095) + base)
          pokeByteOff o 116 (fromIntegral ((w5 `unsafeShiftR` 28) .&. 4095) + base)
          pokeByteOff o 120 (fromIntegral ((w5 `unsafeShiftR` 40) .&. 4095) + base)
          pokeByteOff o 124 (fromIntegral ((w5 `unsafeShiftR` 52) .&. 4095) + base)
          pokeByteOff o 128 (fromIntegral (w6 .&. 4095) + base)
          pokeByteOff o 132 (fromIntegral ((w6 `unsafeShiftR` 12) .&. 4095) + base)
          pokeByteOff o 136 (fromIntegral ((w6 `unsafeShiftR` 24) .&. 4095) + base)
          pokeByteOff o 140 (fromIntegral ((w6 `unsafeShiftR` 36) .&. 4095) + base)
          pokeByteOff o 144 (fromIntegral ((w6 `unsafeShiftR` 48) .&. 4095) + base)
          pokeByteOff o 148 (fromIntegral (((w6 `unsafeShiftR` 60) .|. (w7 `unsafeShiftL` 4)) .&. 4095) + base)
          pokeByteOff o 152 (fromIntegral ((w7 `unsafeShiftR` 8) .&. 4095) + base)
          pokeByteOff o 156 (fromIntegral ((w7 `unsafeShiftR` 20) .&. 4095) + base)
          pokeByteOff o 160 (fromIntegral ((w7 `unsafeShiftR` 32) .&. 4095) + base)
          pokeByteOff o 164 (fromIntegral ((w7 `unsafeShiftR` 44) .&. 4095) + base)
          pokeByteOff o 168 (fromIntegral (((w7 `unsafeShiftR` 56) .|. (w8 `unsafeShiftL` 8)) .&. 4095) + base)
          pokeByteOff o 172 (fromIntegral ((w8 `unsafeShiftR` 4) .&. 4095) + base)
          pokeByteOff o 176 (fromIntegral ((w8 `unsafeShiftR` 16) .&. 4095) + base)
          pokeByteOff o 180 (fromIntegral ((w8 `unsafeShiftR` 28) .&. 4095) + base)
          pokeByteOff o 184 (fromIntegral ((w8 `unsafeShiftR` 40) .&. 4095) + base)
          pokeByteOff o 188 (fromIntegral ((w8 `unsafeShiftR` 52) .&. 4095) + base)
          pokeByteOff o 192 (fromIntegral (w9 .&. 4095) + base)
          pokeByteOff o 196 (fromIntegral ((w9 `unsafeShiftR` 12) .&. 4095) + base)
          pokeByteOff o 200 (fromIntegral ((w9 `unsafeShiftR` 24) .&. 4095) + base)
          pokeByteOff o 204 (fromIntegral ((w9 `unsafeShiftR` 36) .&. 4095) + base)
          pokeByteOff o 208 (fromIntegral ((w9 `unsafeShiftR` 48) .&. 4095) + base)
          pokeByteOff o 212 (fromIntegral (((w9 `unsafeShiftR` 60) .|. (w10 `unsafeShiftL` 4)) .&. 4095) + base)
          pokeByteOff o 216 (fromIntegral ((w10 `unsafeShiftR` 8) .&. 4095) + base)
          pokeByteOff o 220 (fromIntegral ((w10 `unsafeShiftR` 20) .&. 4095) + base)
          pokeByteOff o 224 (fromIntegral ((w10 `unsafeShiftR` 32) .&. 4095) + base)
          pokeByteOff o 228 (fromIntegral ((w10 `unsafeShiftR` 44) .&. 4095) + base)
          pokeByteOff o 232 (fromIntegral (((w10 `unsafeShiftR` 56) .|. (w11 `unsafeShiftL` 8)) .&. 4095) + base)
          pokeByteOff o 236 (fromIntegral ((w11 `unsafeShiftR` 4) .&. 4095) + base)
          pokeByteOff o 240 (fromIntegral ((w11 `unsafeShiftR` 16) .&. 4095) + base)
          pokeByteOff o 244 (fromIntegral ((w11 `unsafeShiftR` 28) .&. 4095) + base)
          pokeByteOff o 248 (fromIntegral ((w11 `unsafeShiftR` 40) .&. 4095) + base)
          pokeByteOff o 252 (fromIntegral ((w11 `unsafeShiftR` 52) .&. 4095) + base)
          go (i `plusPtr` 96) (o `plusPtr` 256) (g + 64)

unpack13 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack13 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          w5 <- peekByteOff i 40 :: IO Word64
          w6 <- peekByteOff i 48 :: IO Word64
          w7 <- peekByteOff i 56 :: IO Word64
          w8 <- peekByteOff i 64 :: IO Word64
          w9 <- peekByteOff i 72 :: IO Word64
          w10 <- peekByteOff i 80 :: IO Word64
          w11 <- peekByteOff i 88 :: IO Word64
          w12 <- peekByteOff i 96 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 8191) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 13) .&. 8191) + base)
          pokeByteOff o 8 (fromIntegral ((w0 `unsafeShiftR` 26) .&. 8191) + base)
          pokeByteOff o 12 (fromIntegral ((w0 `unsafeShiftR` 39) .&. 8191) + base)
          pokeByteOff o 16 (fromIntegral (((w0 `unsafeShiftR` 52) .|. (w1 `unsafeShiftL` 12)) .&. 8191) + base)
          pokeByteOff o 20 (fromIntegral ((w1 `unsafeShiftR` 1) .&. 8191) + base)
          pokeByteOff o 24 (fromIntegral ((w1 `unsafeShiftR` 14) .&. 8191) + base)
          pokeByteOff o 28 (fromIntegral ((w1 `unsafeShiftR` 27) .&. 8191) + base)
          pokeByteOff o 32 (fromIntegral ((w1 `unsafeShiftR` 40) .&. 8191) + base)
          pokeByteOff o 36 (fromIntegral (((w1 `unsafeShiftR` 53) .|. (w2 `unsafeShiftL` 11)) .&. 8191) + base)
          pokeByteOff o 40 (fromIntegral ((w2 `unsafeShiftR` 2) .&. 8191) + base)
          pokeByteOff o 44 (fromIntegral ((w2 `unsafeShiftR` 15) .&. 8191) + base)
          pokeByteOff o 48 (fromIntegral ((w2 `unsafeShiftR` 28) .&. 8191) + base)
          pokeByteOff o 52 (fromIntegral ((w2 `unsafeShiftR` 41) .&. 8191) + base)
          pokeByteOff o 56 (fromIntegral (((w2 `unsafeShiftR` 54) .|. (w3 `unsafeShiftL` 10)) .&. 8191) + base)
          pokeByteOff o 60 (fromIntegral ((w3 `unsafeShiftR` 3) .&. 8191) + base)
          pokeByteOff o 64 (fromIntegral ((w3 `unsafeShiftR` 16) .&. 8191) + base)
          pokeByteOff o 68 (fromIntegral ((w3 `unsafeShiftR` 29) .&. 8191) + base)
          pokeByteOff o 72 (fromIntegral ((w3 `unsafeShiftR` 42) .&. 8191) + base)
          pokeByteOff o 76 (fromIntegral (((w3 `unsafeShiftR` 55) .|. (w4 `unsafeShiftL` 9)) .&. 8191) + base)
          pokeByteOff o 80 (fromIntegral ((w4 `unsafeShiftR` 4) .&. 8191) + base)
          pokeByteOff o 84 (fromIntegral ((w4 `unsafeShiftR` 17) .&. 8191) + base)
          pokeByteOff o 88 (fromIntegral ((w4 `unsafeShiftR` 30) .&. 8191) + base)
          pokeByteOff o 92 (fromIntegral ((w4 `unsafeShiftR` 43) .&. 8191) + base)
          pokeByteOff o 96 (fromIntegral (((w4 `unsafeShiftR` 56) .|. (w5 `unsafeShiftL` 8)) .&. 8191) + base)
          pokeByteOff o 100 (fromIntegral ((w5 `unsafeShiftR` 5) .&. 8191) + base)
          pokeByteOff o 104 (fromIntegral ((w5 `unsafeShiftR` 18) .&. 8191) + base)
          pokeByteOff o 108 (fromIntegral ((w5 `unsafeShiftR` 31) .&. 8191) + base)
          pokeByteOff o 112 (fromIntegral ((w5 `unsafeShiftR` 44) .&. 8191) + base)
          pokeByteOff o 116 (fromIntegral (((w5 `unsafeShiftR` 57) .|. (w6 `unsafeShiftL` 7)) .&. 8191) + base)
          pokeByteOff o 120 (fromIntegral ((w6 `unsafeShiftR` 6) .&. 8191) + base)
          pokeByteOff o 124 (fromIntegral ((w6 `unsafeShiftR` 19) .&. 8191) + base)
          pokeByteOff o 128 (fromIntegral ((w6 `unsafeShiftR` 32) .&. 8191) + base)
          pokeByteOff o 132 (fromIntegral ((w6 `unsafeShiftR` 45) .&. 8191) + base)
          pokeByteOff o 136 (fromIntegral (((w6 `unsafeShiftR` 58) .|. (w7 `unsafeShiftL` 6)) .&. 8191) + base)
          pokeByteOff o 140 (fromIntegral ((w7 `unsafeShiftR` 7) .&. 8191) + base)
          pokeByteOff o 144 (fromIntegral ((w7 `unsafeShiftR` 20) .&. 8191) + base)
          pokeByteOff o 148 (fromIntegral ((w7 `unsafeShiftR` 33) .&. 8191) + base)
          pokeByteOff o 152 (fromIntegral ((w7 `unsafeShiftR` 46) .&. 8191) + base)
          pokeByteOff o 156 (fromIntegral (((w7 `unsafeShiftR` 59) .|. (w8 `unsafeShiftL` 5)) .&. 8191) + base)
          pokeByteOff o 160 (fromIntegral ((w8 `unsafeShiftR` 8) .&. 8191) + base)
          pokeByteOff o 164 (fromIntegral ((w8 `unsafeShiftR` 21) .&. 8191) + base)
          pokeByteOff o 168 (fromIntegral ((w8 `unsafeShiftR` 34) .&. 8191) + base)
          pokeByteOff o 172 (fromIntegral ((w8 `unsafeShiftR` 47) .&. 8191) + base)
          pokeByteOff o 176 (fromIntegral (((w8 `unsafeShiftR` 60) .|. (w9 `unsafeShiftL` 4)) .&. 8191) + base)
          pokeByteOff o 180 (fromIntegral ((w9 `unsafeShiftR` 9) .&. 8191) + base)
          pokeByteOff o 184 (fromIntegral ((w9 `unsafeShiftR` 22) .&. 8191) + base)
          pokeByteOff o 188 (fromIntegral ((w9 `unsafeShiftR` 35) .&. 8191) + base)
          pokeByteOff o 192 (fromIntegral ((w9 `unsafeShiftR` 48) .&. 8191) + base)
          pokeByteOff o 196 (fromIntegral (((w9 `unsafeShiftR` 61) .|. (w10 `unsafeShiftL` 3)) .&. 8191) + base)
          pokeByteOff o 200 (fromIntegral ((w10 `unsafeShiftR` 10) .&. 8191) + base)
          pokeByteOff o 204 (fromIntegral ((w10 `unsafeShiftR` 23) .&. 8191) + base)
          pokeByteOff o 208 (fromIntegral ((w10 `unsafeShiftR` 36) .&. 8191) + base)
          pokeByteOff o 212 (fromIntegral ((w10 `unsafeShiftR` 49) .&. 8191) + base)
          pokeByteOff o 216 (fromIntegral (((w10 `unsafeShiftR` 62) .|. (w11 `unsafeShiftL` 2)) .&. 8191) + base)
          pokeByteOff o 220 (fromIntegral ((w11 `unsafeShiftR` 11) .&. 8191) + base)
          pokeByteOff o 224 (fromIntegral ((w11 `unsafeShiftR` 24) .&. 8191) + base)
          pokeByteOff o 228 (fromIntegral ((w11 `unsafeShiftR` 37) .&. 8191) + base)
          pokeByteOff o 232 (fromIntegral ((w11 `unsafeShiftR` 50) .&. 8191) + base)
          pokeByteOff o 236 (fromIntegral (((w11 `unsafeShiftR` 63) .|. (w12 `unsafeShiftL` 1)) .&. 8191) + base)
          pokeByteOff o 240 (fromIntegral ((w12 `unsafeShiftR` 12) .&. 8191) + base)
          pokeByteOff o 244 (fromIntegral ((w12 `unsafeShiftR` 25) .&. 8191) + base)
          pokeByteOff o 248 (fromIntegral ((w12 `unsafeShiftR` 38) .&. 8191) + base)
          pokeByteOff o 252 (fromIntegral ((w12 `unsafeShiftR` 51) .&. 8191) + base)
          go (i `plusPtr` 104) (o `plusPtr` 256) (g + 64)

unpack14 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack14 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          w5 <- peekByteOff i 40 :: IO Word64
          w6 <- peekByteOff i 48 :: IO Word64
          w7 <- peekByteOff i 56 :: IO Word64
          w8 <- peekByteOff i 64 :: IO Word64
          w9 <- peekByteOff i 72 :: IO Word64
          w10 <- peekByteOff i 80 :: IO Word64
          w11 <- peekByteOff i 88 :: IO Word64
          w12 <- peekByteOff i 96 :: IO Word64
          w13 <- peekByteOff i 104 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 16383) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 14) .&. 16383) + base)
          pokeByteOff o 8 (fromIntegral ((w0 `unsafeShiftR` 28) .&. 16383) + base)
          pokeByteOff o 12 (fromIntegral ((w0 `unsafeShiftR` 42) .&. 16383) + base)
          pokeByteOff o 16 (fromIntegral (((w0 `unsafeShiftR` 56) .|. (w1 `unsafeShiftL` 8)) .&. 16383) + base)
          pokeByteOff o 20 (fromIntegral ((w1 `unsafeShiftR` 6) .&. 16383) + base)
          pokeByteOff o 24 (fromIntegral ((w1 `unsafeShiftR` 20) .&. 16383) + base)
          pokeByteOff o 28 (fromIntegral ((w1 `unsafeShiftR` 34) .&. 16383) + base)
          pokeByteOff o 32 (fromIntegral ((w1 `unsafeShiftR` 48) .&. 16383) + base)
          pokeByteOff o 36 (fromIntegral (((w1 `unsafeShiftR` 62) .|. (w2 `unsafeShiftL` 2)) .&. 16383) + base)
          pokeByteOff o 40 (fromIntegral ((w2 `unsafeShiftR` 12) .&. 16383) + base)
          pokeByteOff o 44 (fromIntegral ((w2 `unsafeShiftR` 26) .&. 16383) + base)
          pokeByteOff o 48 (fromIntegral ((w2 `unsafeShiftR` 40) .&. 16383) + base)
          pokeByteOff o 52 (fromIntegral (((w2 `unsafeShiftR` 54) .|. (w3 `unsafeShiftL` 10)) .&. 16383) + base)
          pokeByteOff o 56 (fromIntegral ((w3 `unsafeShiftR` 4) .&. 16383) + base)
          pokeByteOff o 60 (fromIntegral ((w3 `unsafeShiftR` 18) .&. 16383) + base)
          pokeByteOff o 64 (fromIntegral ((w3 `unsafeShiftR` 32) .&. 16383) + base)
          pokeByteOff o 68 (fromIntegral ((w3 `unsafeShiftR` 46) .&. 16383) + base)
          pokeByteOff o 72 (fromIntegral (((w3 `unsafeShiftR` 60) .|. (w4 `unsafeShiftL` 4)) .&. 16383) + base)
          pokeByteOff o 76 (fromIntegral ((w4 `unsafeShiftR` 10) .&. 16383) + base)
          pokeByteOff o 80 (fromIntegral ((w4 `unsafeShiftR` 24) .&. 16383) + base)
          pokeByteOff o 84 (fromIntegral ((w4 `unsafeShiftR` 38) .&. 16383) + base)
          pokeByteOff o 88 (fromIntegral (((w4 `unsafeShiftR` 52) .|. (w5 `unsafeShiftL` 12)) .&. 16383) + base)
          pokeByteOff o 92 (fromIntegral ((w5 `unsafeShiftR` 2) .&. 16383) + base)
          pokeByteOff o 96 (fromIntegral ((w5 `unsafeShiftR` 16) .&. 16383) + base)
          pokeByteOff o 100 (fromIntegral ((w5 `unsafeShiftR` 30) .&. 16383) + base)
          pokeByteOff o 104 (fromIntegral ((w5 `unsafeShiftR` 44) .&. 16383) + base)
          pokeByteOff o 108 (fromIntegral (((w5 `unsafeShiftR` 58) .|. (w6 `unsafeShiftL` 6)) .&. 16383) + base)
          pokeByteOff o 112 (fromIntegral ((w6 `unsafeShiftR` 8) .&. 16383) + base)
          pokeByteOff o 116 (fromIntegral ((w6 `unsafeShiftR` 22) .&. 16383) + base)
          pokeByteOff o 120 (fromIntegral ((w6 `unsafeShiftR` 36) .&. 16383) + base)
          pokeByteOff o 124 (fromIntegral ((w6 `unsafeShiftR` 50) .&. 16383) + base)
          pokeByteOff o 128 (fromIntegral (w7 .&. 16383) + base)
          pokeByteOff o 132 (fromIntegral ((w7 `unsafeShiftR` 14) .&. 16383) + base)
          pokeByteOff o 136 (fromIntegral ((w7 `unsafeShiftR` 28) .&. 16383) + base)
          pokeByteOff o 140 (fromIntegral ((w7 `unsafeShiftR` 42) .&. 16383) + base)
          pokeByteOff o 144 (fromIntegral (((w7 `unsafeShiftR` 56) .|. (w8 `unsafeShiftL` 8)) .&. 16383) + base)
          pokeByteOff o 148 (fromIntegral ((w8 `unsafeShiftR` 6) .&. 16383) + base)
          pokeByteOff o 152 (fromIntegral ((w8 `unsafeShiftR` 20) .&. 16383) + base)
          pokeByteOff o 156 (fromIntegral ((w8 `unsafeShiftR` 34) .&. 16383) + base)
          pokeByteOff o 160 (fromIntegral ((w8 `unsafeShiftR` 48) .&. 16383) + base)
          pokeByteOff o 164 (fromIntegral (((w8 `unsafeShiftR` 62) .|. (w9 `unsafeShiftL` 2)) .&. 16383) + base)
          pokeByteOff o 168 (fromIntegral ((w9 `unsafeShiftR` 12) .&. 16383) + base)
          pokeByteOff o 172 (fromIntegral ((w9 `unsafeShiftR` 26) .&. 16383) + base)
          pokeByteOff o 176 (fromIntegral ((w9 `unsafeShiftR` 40) .&. 16383) + base)
          pokeByteOff o 180 (fromIntegral (((w9 `unsafeShiftR` 54) .|. (w10 `unsafeShiftL` 10)) .&. 16383) + base)
          pokeByteOff o 184 (fromIntegral ((w10 `unsafeShiftR` 4) .&. 16383) + base)
          pokeByteOff o 188 (fromIntegral ((w10 `unsafeShiftR` 18) .&. 16383) + base)
          pokeByteOff o 192 (fromIntegral ((w10 `unsafeShiftR` 32) .&. 16383) + base)
          pokeByteOff o 196 (fromIntegral ((w10 `unsafeShiftR` 46) .&. 16383) + base)
          pokeByteOff o 200 (fromIntegral (((w10 `unsafeShiftR` 60) .|. (w11 `unsafeShiftL` 4)) .&. 16383) + base)
          pokeByteOff o 204 (fromIntegral ((w11 `unsafeShiftR` 10) .&. 16383) + base)
          pokeByteOff o 208 (fromIntegral ((w11 `unsafeShiftR` 24) .&. 16383) + base)
          pokeByteOff o 212 (fromIntegral ((w11 `unsafeShiftR` 38) .&. 16383) + base)
          pokeByteOff o 216 (fromIntegral (((w11 `unsafeShiftR` 52) .|. (w12 `unsafeShiftL` 12)) .&. 16383) + base)
          pokeByteOff o 220 (fromIntegral ((w12 `unsafeShiftR` 2) .&. 16383) + base)
          pokeByteOff o 224 (fromIntegral ((w12 `unsafeShiftR` 16) .&. 16383) + base)
          pokeByteOff o 228 (fromIntegral ((w12 `unsafeShiftR` 30) .&. 16383) + base)
          pokeByteOff o 232 (fromIntegral ((w12 `unsafeShiftR` 44) .&. 16383) + base)
          pokeByteOff o 236 (fromIntegral (((w12 `unsafeShiftR` 58) .|. (w13 `unsafeShiftL` 6)) .&. 16383) + base)
          pokeByteOff o 240 (fromIntegral ((w13 `unsafeShiftR` 8) .&. 16383) + base)
          pokeByteOff o 244 (fromIntegral ((w13 `unsafeShiftR` 22) .&. 16383) + base)
          pokeByteOff o 248 (fromIntegral ((w13 `unsafeShiftR` 36) .&. 16383) + base)
          pokeByteOff o 252 (fromIntegral ((w13 `unsafeShiftR` 50) .&. 16383) + base)
          go (i `plusPtr` 112) (o `plusPtr` 256) (g + 64)

unpack15 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack15 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          w5 <- peekByteOff i 40 :: IO Word64
          w6 <- peekByteOff i 48 :: IO Word64
          w7 <- peekByteOff i 56 :: IO Word64
          w8 <- peekByteOff i 64 :: IO Word64
          w9 <- peekByteOff i 72 :: IO Word64
          w10 <- peekByteOff i 80 :: IO Word64
          w11 <- peekByteOff i 88 :: IO Word64
          w12 <- peekByteOff i 96 :: IO Word64
          w13 <- peekByteOff i 104 :: IO Word64
          w14 <- peekByteOff i 112 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 32767) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 15) .&. 32767) + base)
          pokeByteOff o 8 (fromIntegral ((w0 `unsafeShiftR` 30) .&. 32767) + base)
          pokeByteOff o 12 (fromIntegral ((w0 `unsafeShiftR` 45) .&. 32767) + base)
          pokeByteOff o 16 (fromIntegral (((w0 `unsafeShiftR` 60) .|. (w1 `unsafeShiftL` 4)) .&. 32767) + base)
          pokeByteOff o 20 (fromIntegral ((w1 `unsafeShiftR` 11) .&. 32767) + base)
          pokeByteOff o 24 (fromIntegral ((w1 `unsafeShiftR` 26) .&. 32767) + base)
          pokeByteOff o 28 (fromIntegral ((w1 `unsafeShiftR` 41) .&. 32767) + base)
          pokeByteOff o 32 (fromIntegral (((w1 `unsafeShiftR` 56) .|. (w2 `unsafeShiftL` 8)) .&. 32767) + base)
          pokeByteOff o 36 (fromIntegral ((w2 `unsafeShiftR` 7) .&. 32767) + base)
          pokeByteOff o 40 (fromIntegral ((w2 `unsafeShiftR` 22) .&. 32767) + base)
          pokeByteOff o 44 (fromIntegral ((w2 `unsafeShiftR` 37) .&. 32767) + base)
          pokeByteOff o 48 (fromIntegral (((w2 `unsafeShiftR` 52) .|. (w3 `unsafeShiftL` 12)) .&. 32767) + base)
          pokeByteOff o 52 (fromIntegral ((w3 `unsafeShiftR` 3) .&. 32767) + base)
          pokeByteOff o 56 (fromIntegral ((w3 `unsafeShiftR` 18) .&. 32767) + base)
          pokeByteOff o 60 (fromIntegral ((w3 `unsafeShiftR` 33) .&. 32767) + base)
          pokeByteOff o 64 (fromIntegral ((w3 `unsafeShiftR` 48) .&. 32767) + base)
          pokeByteOff o 68 (fromIntegral (((w3 `unsafeShiftR` 63) .|. (w4 `unsafeShiftL` 1)) .&. 32767) + base)
          pokeByteOff o 72 (fromIntegral ((w4 `unsafeShiftR` 14) .&. 32767) + base)
          pokeByteOff o 76 (fromIntegral ((w4 `unsafeShiftR` 29) .&. 32767) + base)
          pokeByteOff o 80 (fromIntegral ((w4 `unsafeShiftR` 44) .&. 32767) + base)
          pokeByteOff o 84 (fromIntegral (((w4 `unsafeShiftR` 59) .|. (w5 `unsafeShiftL` 5)) .&. 32767) + base)
          pokeByteOff o 88 (fromIntegral ((w5 `unsafeShiftR` 10) .&. 32767) + base)
          pokeByteOff o 92 (fromIntegral ((w5 `unsafeShiftR` 25) .&. 32767) + base)
          pokeByteOff o 96 (fromIntegral ((w5 `unsafeShiftR` 40) .&. 32767) + base)
          pokeByteOff o 100 (fromIntegral (((w5 `unsafeShiftR` 55) .|. (w6 `unsafeShiftL` 9)) .&. 32767) + base)
          pokeByteOff o 104 (fromIntegral ((w6 `unsafeShiftR` 6) .&. 32767) + base)
          pokeByteOff o 108 (fromIntegral ((w6 `unsafeShiftR` 21) .&. 32767) + base)
          pokeByteOff o 112 (fromIntegral ((w6 `unsafeShiftR` 36) .&. 32767) + base)
          pokeByteOff o 116 (fromIntegral (((w6 `unsafeShiftR` 51) .|. (w7 `unsafeShiftL` 13)) .&. 32767) + base)
          pokeByteOff o 120 (fromIntegral ((w7 `unsafeShiftR` 2) .&. 32767) + base)
          pokeByteOff o 124 (fromIntegral ((w7 `unsafeShiftR` 17) .&. 32767) + base)
          pokeByteOff o 128 (fromIntegral ((w7 `unsafeShiftR` 32) .&. 32767) + base)
          pokeByteOff o 132 (fromIntegral ((w7 `unsafeShiftR` 47) .&. 32767) + base)
          pokeByteOff o 136 (fromIntegral (((w7 `unsafeShiftR` 62) .|. (w8 `unsafeShiftL` 2)) .&. 32767) + base)
          pokeByteOff o 140 (fromIntegral ((w8 `unsafeShiftR` 13) .&. 32767) + base)
          pokeByteOff o 144 (fromIntegral ((w8 `unsafeShiftR` 28) .&. 32767) + base)
          pokeByteOff o 148 (fromIntegral ((w8 `unsafeShiftR` 43) .&. 32767) + base)
          pokeByteOff o 152 (fromIntegral (((w8 `unsafeShiftR` 58) .|. (w9 `unsafeShiftL` 6)) .&. 32767) + base)
          pokeByteOff o 156 (fromIntegral ((w9 `unsafeShiftR` 9) .&. 32767) + base)
          pokeByteOff o 160 (fromIntegral ((w9 `unsafeShiftR` 24) .&. 32767) + base)
          pokeByteOff o 164 (fromIntegral ((w9 `unsafeShiftR` 39) .&. 32767) + base)
          pokeByteOff o 168 (fromIntegral (((w9 `unsafeShiftR` 54) .|. (w10 `unsafeShiftL` 10)) .&. 32767) + base)
          pokeByteOff o 172 (fromIntegral ((w10 `unsafeShiftR` 5) .&. 32767) + base)
          pokeByteOff o 176 (fromIntegral ((w10 `unsafeShiftR` 20) .&. 32767) + base)
          pokeByteOff o 180 (fromIntegral ((w10 `unsafeShiftR` 35) .&. 32767) + base)
          pokeByteOff o 184 (fromIntegral (((w10 `unsafeShiftR` 50) .|. (w11 `unsafeShiftL` 14)) .&. 32767) + base)
          pokeByteOff o 188 (fromIntegral ((w11 `unsafeShiftR` 1) .&. 32767) + base)
          pokeByteOff o 192 (fromIntegral ((w11 `unsafeShiftR` 16) .&. 32767) + base)
          pokeByteOff o 196 (fromIntegral ((w11 `unsafeShiftR` 31) .&. 32767) + base)
          pokeByteOff o 200 (fromIntegral ((w11 `unsafeShiftR` 46) .&. 32767) + base)
          pokeByteOff o 204 (fromIntegral (((w11 `unsafeShiftR` 61) .|. (w12 `unsafeShiftL` 3)) .&. 32767) + base)
          pokeByteOff o 208 (fromIntegral ((w12 `unsafeShiftR` 12) .&. 32767) + base)
          pokeByteOff o 212 (fromIntegral ((w12 `unsafeShiftR` 27) .&. 32767) + base)
          pokeByteOff o 216 (fromIntegral ((w12 `unsafeShiftR` 42) .&. 32767) + base)
          pokeByteOff o 220 (fromIntegral (((w12 `unsafeShiftR` 57) .|. (w13 `unsafeShiftL` 7)) .&. 32767) + base)
          pokeByteOff o 224 (fromIntegral ((w13 `unsafeShiftR` 8) .&. 32767) + base)
          pokeByteOff o 228 (fromIntegral ((w13 `unsafeShiftR` 23) .&. 32767) + base)
          pokeByteOff o 232 (fromIntegral ((w13 `unsafeShiftR` 38) .&. 32767) + base)
          pokeByteOff o 236 (fromIntegral (((w13 `unsafeShiftR` 53) .|. (w14 `unsafeShiftL` 11)) .&. 32767) + base)
          pokeByteOff o 240 (fromIntegral ((w14 `unsafeShiftR` 4) .&. 32767) + base)
          pokeByteOff o 244 (fromIntegral ((w14 `unsafeShiftR` 19) .&. 32767) + base)
          pokeByteOff o 248 (fromIntegral ((w14 `unsafeShiftR` 34) .&. 32767) + base)
          pokeByteOff o 252 (fromIntegral ((w14 `unsafeShiftR` 49) .&. 32767) + base)
          go (i `plusPtr` 120) (o `plusPtr` 256) (g + 64)

unpack16 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack16 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          v0 <- peekByteOff i 0 :: IO Word16
          pokeByteOff o 0 (fromIntegral v0 + base)
          v1 <- peekByteOff i 2 :: IO Word16
          pokeByteOff o 4 (fromIntegral v1 + base)
          v2 <- peekByteOff i 4 :: IO Word16
          pokeByteOff o 8 (fromIntegral v2 + base)
          v3 <- peekByteOff i 6 :: IO Word16
          pokeByteOff o 12 (fromIntegral v3 + base)
          v4 <- peekByteOff i 8 :: IO Word16
          pokeByteOff o 16 (fromIntegral v4 + base)
          v5 <- peekByteOff i 10 :: IO Word16
          pokeByteOff o 20 (fromIntegral v5 + base)
          v6 <- peekByteOff i 12 :: IO Word16
          pokeByteOff o 24 (fromIntegral v6 + base)
          v7 <- peekByteOff i 14 :: IO Word16
          pokeByteOff o 28 (fromIntegral v7 + base)
          v8 <- peekByteOff i 16 :: IO Word16
          pokeByteOff o 32 (fromIntegral v8 + base)
          v9 <- peekByteOff i 18 :: IO Word16
          pokeByteOff o 36 (fromIntegral v9 + base)
          v10 <- peekByteOff i 20 :: IO Word16
          pokeByteOff o 40 (fromIntegral v10 + base)
          v11 <- peekByteOff i 22 :: IO Word16
          pokeByteOff o 44 (fromIntegral v11 + base)
          v12 <- peekByteOff i 24 :: IO Word16
          pokeByteOff o 48 (fromIntegral v12 + base)
          v13 <- peekByteOff i 26 :: IO Word16
          pokeByteOff o 52 (fromIntegral v13 + base)
          v14 <- peekByteOff i 28 :: IO Word16
          pokeByteOff o 56 (fromIntegral v14 + base)
          v15 <- peekByteOff i 30 :: IO Word16
          pokeByteOff o 60 (fromIntegral v15 + base)
          v16 <- peekByteOff i 32 :: IO Word16
          pokeByteOff o 64 (fromIntegral v16 + base)
          v17 <- peekByteOff i 34 :: IO Word16
          pokeByteOff o 68 (fromIntegral v17 + base)
          v18 <- peekByteOff i 36 :: IO Word16
          pokeByteOff o 72 (fromIntegral v18 + base)
          v19 <- peekByteOff i 38 :: IO Word16
          pokeByteOff o 76 (fromIntegral v19 + base)
          v20 <- peekByteOff i 40 :: IO Word16
          pokeByteOff o 80 (fromIntegral v20 + base)
          v21 <- peekByteOff i 42 :: IO Word16
          pokeByteOff o 84 (fromIntegral v21 + base)
          v22 <- peekByteOff i 44 :: IO Word16
          pokeByteOff o 88 (fromIntegral v22 + base)
          v23 <- peekByteOff i 46 :: IO Word16
          pokeByteOff o 92 (fromIntegral v23 + base)
          v24 <- peekByteOff i 48 :: IO Word16
          pokeByteOff o 96 (fromIntegral v24 + base)
          v25 <- peekByteOff i 50 :: IO Word16
          pokeByteOff o 100 (fromIntegral v25 + base)
          v26 <- peekByteOff i 52 :: IO Word16
          pokeByteOff o 104 (fromIntegral v26 + base)
          v27 <- peekByteOff i 54 :: IO Word16
          pokeByteOff o 108 (fromIntegral v27 + base)
          v28 <- peekByteOff i 56 :: IO Word16
          pokeByteOff o 112 (fromIntegral v28 + base)
          v29 <- peekByteOff i 58 :: IO Word16
          pokeByteOff o 116 (fromIntegral v29 + base)
          v30 <- peekByteOff i 60 :: IO Word16
          pokeByteOff o 120 (fromIntegral v30 + base)
          v31 <- peekByteOff i 62 :: IO Word16
          pokeByteOff o 124 (fromIntegral v31 + base)
          v32 <- peekByteOff i 64 :: IO Word16
          pokeByteOff o 128 (fromIntegral v32 + base)
          v33 <- peekByteOff i 66 :: IO Word16
          pokeByteOff o 132 (fromIntegral v33 + base)
          v34 <- peekByteOff i 68 :: IO Word16
          pokeByteOff o 136 (fromIntegral v34 + base)
          v35 <- peekByteOff i 70 :: IO Word16
          pokeByteOff o 140 (fromIntegral v35 + base)
          v36 <- peekByteOff i 72 :: IO Word16
          pokeByteOff o 144 (fromIntegral v36 + base)
          v37 <- peekByteOff i 74 :: IO Word16
          pokeByteOff o 148 (fromIntegral v37 + base)
          v38 <- peekByteOff i 76 :: IO Word16
          pokeByteOff o 152 (fromIntegral v38 + base)
          v39 <- peekByteOff i 78 :: IO Word16
          pokeByteOff o 156 (fromIntegral v39 + base)
          v40 <- peekByteOff i 80 :: IO Word16
          pokeByteOff o 160 (fromIntegral v40 + base)
          v41 <- peekByteOff i 82 :: IO Word16
          pokeByteOff o 164 (fromIntegral v41 + base)
          v42 <- peekByteOff i 84 :: IO Word16
          pokeByteOff o 168 (fromIntegral v42 + base)
          v43 <- peekByteOff i 86 :: IO Word16
          pokeByteOff o 172 (fromIntegral v43 + base)
          v44 <- peekByteOff i 88 :: IO Word16
          pokeByteOff o 176 (fromIntegral v44 + base)
          v45 <- peekByteOff i 90 :: IO Word16
          pokeByteOff o 180 (fromIntegral v45 + base)
          v46 <- peekByteOff i 92 :: IO Word16
          pokeByteOff o 184 (fromIntegral v46 + base)
          v47 <- peekByteOff i 94 :: IO Word16
          pokeByteOff o 188 (fromIntegral v47 + base)
          v48 <- peekByteOff i 96 :: IO Word16
          pokeByteOff o 192 (fromIntegral v48 + base)
          v49 <- peekByteOff i 98 :: IO Word16
          pokeByteOff o 196 (fromIntegral v49 + base)
          v50 <- peekByteOff i 100 :: IO Word16
          pokeByteOff o 200 (fromIntegral v50 + base)
          v51 <- peekByteOff i 102 :: IO Word16
          pokeByteOff o 204 (fromIntegral v51 + base)
          v52 <- peekByteOff i 104 :: IO Word16
          pokeByteOff o 208 (fromIntegral v52 + base)
          v53 <- peekByteOff i 106 :: IO Word16
          pokeByteOff o 212 (fromIntegral v53 + base)
          v54 <- peekByteOff i 108 :: IO Word16
          pokeByteOff o 216 (fromIntegral v54 + base)
          v55 <- peekByteOff i 110 :: IO Word16
          pokeByteOff o 220 (fromIntegral v55 + base)
          v56 <- peekByteOff i 112 :: IO Word16
          pokeByteOff o 224 (fromIntegral v56 + base)
          v57 <- peekByteOff i 114 :: IO Word16
          pokeByteOff o 228 (fromIntegral v57 + base)
          v58 <- peekByteOff i 116 :: IO Word16
          pokeByteOff o 232 (fromIntegral v58 + base)
          v59 <- peekByteOff i 118 :: IO Word16
          pokeByteOff o 236 (fromIntegral v59 + base)
          v60 <- peekByteOff i 120 :: IO Word16
          pokeByteOff o 240 (fromIntegral v60 + base)
          v61 <- peekByteOff i 122 :: IO Word16
          pokeByteOff o 244 (fromIntegral v61 + base)
          v62 <- peekByteOff i 124 :: IO Word16
          pokeByteOff o 248 (fromIntegral v62 + base)
          v63 <- peekByteOff i 126 :: IO Word16
          pokeByteOff o 252 (fromIntegral v63 + base)
          go (i `plusPtr` 128) (o `plusPtr` 256) (g + 64)

unpack17 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack17 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          w5 <- peekByteOff i 40 :: IO Word64
          w6 <- peekByteOff i 48 :: IO Word64
          w7 <- peekByteOff i 56 :: IO Word64
          w8 <- peekByteOff i 64 :: IO Word64
          w9 <- peekByteOff i 72 :: IO Word64
          w10 <- peekByteOff i 80 :: IO Word64
          w11 <- peekByteOff i 88 :: IO Word64
          w12 <- peekByteOff i 96 :: IO Word64
          w13 <- peekByteOff i 104 :: IO Word64
          w14 <- peekByteOff i 112 :: IO Word64
          w15 <- peekByteOff i 120 :: IO Word64
          w16 <- peekByteOff i 128 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 131071) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 17) .&. 131071) + base)
          pokeByteOff o 8 (fromIntegral ((w0 `unsafeShiftR` 34) .&. 131071) + base)
          pokeByteOff o 12 (fromIntegral (((w0 `unsafeShiftR` 51) .|. (w1 `unsafeShiftL` 13)) .&. 131071) + base)
          pokeByteOff o 16 (fromIntegral ((w1 `unsafeShiftR` 4) .&. 131071) + base)
          pokeByteOff o 20 (fromIntegral ((w1 `unsafeShiftR` 21) .&. 131071) + base)
          pokeByteOff o 24 (fromIntegral ((w1 `unsafeShiftR` 38) .&. 131071) + base)
          pokeByteOff o 28 (fromIntegral (((w1 `unsafeShiftR` 55) .|. (w2 `unsafeShiftL` 9)) .&. 131071) + base)
          pokeByteOff o 32 (fromIntegral ((w2 `unsafeShiftR` 8) .&. 131071) + base)
          pokeByteOff o 36 (fromIntegral ((w2 `unsafeShiftR` 25) .&. 131071) + base)
          pokeByteOff o 40 (fromIntegral ((w2 `unsafeShiftR` 42) .&. 131071) + base)
          pokeByteOff o 44 (fromIntegral (((w2 `unsafeShiftR` 59) .|. (w3 `unsafeShiftL` 5)) .&. 131071) + base)
          pokeByteOff o 48 (fromIntegral ((w3 `unsafeShiftR` 12) .&. 131071) + base)
          pokeByteOff o 52 (fromIntegral ((w3 `unsafeShiftR` 29) .&. 131071) + base)
          pokeByteOff o 56 (fromIntegral ((w3 `unsafeShiftR` 46) .&. 131071) + base)
          pokeByteOff o 60 (fromIntegral (((w3 `unsafeShiftR` 63) .|. (w4 `unsafeShiftL` 1)) .&. 131071) + base)
          pokeByteOff o 64 (fromIntegral ((w4 `unsafeShiftR` 16) .&. 131071) + base)
          pokeByteOff o 68 (fromIntegral ((w4 `unsafeShiftR` 33) .&. 131071) + base)
          pokeByteOff o 72 (fromIntegral (((w4 `unsafeShiftR` 50) .|. (w5 `unsafeShiftL` 14)) .&. 131071) + base)
          pokeByteOff o 76 (fromIntegral ((w5 `unsafeShiftR` 3) .&. 131071) + base)
          pokeByteOff o 80 (fromIntegral ((w5 `unsafeShiftR` 20) .&. 131071) + base)
          pokeByteOff o 84 (fromIntegral ((w5 `unsafeShiftR` 37) .&. 131071) + base)
          pokeByteOff o 88 (fromIntegral (((w5 `unsafeShiftR` 54) .|. (w6 `unsafeShiftL` 10)) .&. 131071) + base)
          pokeByteOff o 92 (fromIntegral ((w6 `unsafeShiftR` 7) .&. 131071) + base)
          pokeByteOff o 96 (fromIntegral ((w6 `unsafeShiftR` 24) .&. 131071) + base)
          pokeByteOff o 100 (fromIntegral ((w6 `unsafeShiftR` 41) .&. 131071) + base)
          pokeByteOff o 104 (fromIntegral (((w6 `unsafeShiftR` 58) .|. (w7 `unsafeShiftL` 6)) .&. 131071) + base)
          pokeByteOff o 108 (fromIntegral ((w7 `unsafeShiftR` 11) .&. 131071) + base)
          pokeByteOff o 112 (fromIntegral ((w7 `unsafeShiftR` 28) .&. 131071) + base)
          pokeByteOff o 116 (fromIntegral ((w7 `unsafeShiftR` 45) .&. 131071) + base)
          pokeByteOff o 120 (fromIntegral (((w7 `unsafeShiftR` 62) .|. (w8 `unsafeShiftL` 2)) .&. 131071) + base)
          pokeByteOff o 124 (fromIntegral ((w8 `unsafeShiftR` 15) .&. 131071) + base)
          pokeByteOff o 128 (fromIntegral ((w8 `unsafeShiftR` 32) .&. 131071) + base)
          pokeByteOff o 132 (fromIntegral (((w8 `unsafeShiftR` 49) .|. (w9 `unsafeShiftL` 15)) .&. 131071) + base)
          pokeByteOff o 136 (fromIntegral ((w9 `unsafeShiftR` 2) .&. 131071) + base)
          pokeByteOff o 140 (fromIntegral ((w9 `unsafeShiftR` 19) .&. 131071) + base)
          pokeByteOff o 144 (fromIntegral ((w9 `unsafeShiftR` 36) .&. 131071) + base)
          pokeByteOff o 148 (fromIntegral (((w9 `unsafeShiftR` 53) .|. (w10 `unsafeShiftL` 11)) .&. 131071) + base)
          pokeByteOff o 152 (fromIntegral ((w10 `unsafeShiftR` 6) .&. 131071) + base)
          pokeByteOff o 156 (fromIntegral ((w10 `unsafeShiftR` 23) .&. 131071) + base)
          pokeByteOff o 160 (fromIntegral ((w10 `unsafeShiftR` 40) .&. 131071) + base)
          pokeByteOff o 164 (fromIntegral (((w10 `unsafeShiftR` 57) .|. (w11 `unsafeShiftL` 7)) .&. 131071) + base)
          pokeByteOff o 168 (fromIntegral ((w11 `unsafeShiftR` 10) .&. 131071) + base)
          pokeByteOff o 172 (fromIntegral ((w11 `unsafeShiftR` 27) .&. 131071) + base)
          pokeByteOff o 176 (fromIntegral ((w11 `unsafeShiftR` 44) .&. 131071) + base)
          pokeByteOff o 180 (fromIntegral (((w11 `unsafeShiftR` 61) .|. (w12 `unsafeShiftL` 3)) .&. 131071) + base)
          pokeByteOff o 184 (fromIntegral ((w12 `unsafeShiftR` 14) .&. 131071) + base)
          pokeByteOff o 188 (fromIntegral ((w12 `unsafeShiftR` 31) .&. 131071) + base)
          pokeByteOff o 192 (fromIntegral (((w12 `unsafeShiftR` 48) .|. (w13 `unsafeShiftL` 16)) .&. 131071) + base)
          pokeByteOff o 196 (fromIntegral ((w13 `unsafeShiftR` 1) .&. 131071) + base)
          pokeByteOff o 200 (fromIntegral ((w13 `unsafeShiftR` 18) .&. 131071) + base)
          pokeByteOff o 204 (fromIntegral ((w13 `unsafeShiftR` 35) .&. 131071) + base)
          pokeByteOff o 208 (fromIntegral (((w13 `unsafeShiftR` 52) .|. (w14 `unsafeShiftL` 12)) .&. 131071) + base)
          pokeByteOff o 212 (fromIntegral ((w14 `unsafeShiftR` 5) .&. 131071) + base)
          pokeByteOff o 216 (fromIntegral ((w14 `unsafeShiftR` 22) .&. 131071) + base)
          pokeByteOff o 220 (fromIntegral ((w14 `unsafeShiftR` 39) .&. 131071) + base)
          pokeByteOff o 224 (fromIntegral (((w14 `unsafeShiftR` 56) .|. (w15 `unsafeShiftL` 8)) .&. 131071) + base)
          pokeByteOff o 228 (fromIntegral ((w15 `unsafeShiftR` 9) .&. 131071) + base)
          pokeByteOff o 232 (fromIntegral ((w15 `unsafeShiftR` 26) .&. 131071) + base)
          pokeByteOff o 236 (fromIntegral ((w15 `unsafeShiftR` 43) .&. 131071) + base)
          pokeByteOff o 240 (fromIntegral (((w15 `unsafeShiftR` 60) .|. (w16 `unsafeShiftL` 4)) .&. 131071) + base)
          pokeByteOff o 244 (fromIntegral ((w16 `unsafeShiftR` 13) .&. 131071) + base)
          pokeByteOff o 248 (fromIntegral ((w16 `unsafeShiftR` 30) .&. 131071) + base)
          pokeByteOff o 252 (fromIntegral ((w16 `unsafeShiftR` 47) .&. 131071) + base)
          go (i `plusPtr` 136) (o `plusPtr` 256) (g + 64)

unpack18 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack18 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          w5 <- peekByteOff i 40 :: IO Word64
          w6 <- peekByteOff i 48 :: IO Word64
          w7 <- peekByteOff i 56 :: IO Word64
          w8 <- peekByteOff i 64 :: IO Word64
          w9 <- peekByteOff i 72 :: IO Word64
          w10 <- peekByteOff i 80 :: IO Word64
          w11 <- peekByteOff i 88 :: IO Word64
          w12 <- peekByteOff i 96 :: IO Word64
          w13 <- peekByteOff i 104 :: IO Word64
          w14 <- peekByteOff i 112 :: IO Word64
          w15 <- peekByteOff i 120 :: IO Word64
          w16 <- peekByteOff i 128 :: IO Word64
          w17 <- peekByteOff i 136 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 262143) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 18) .&. 262143) + base)
          pokeByteOff o 8 (fromIntegral ((w0 `unsafeShiftR` 36) .&. 262143) + base)
          pokeByteOff o 12 (fromIntegral (((w0 `unsafeShiftR` 54) .|. (w1 `unsafeShiftL` 10)) .&. 262143) + base)
          pokeByteOff o 16 (fromIntegral ((w1 `unsafeShiftR` 8) .&. 262143) + base)
          pokeByteOff o 20 (fromIntegral ((w1 `unsafeShiftR` 26) .&. 262143) + base)
          pokeByteOff o 24 (fromIntegral ((w1 `unsafeShiftR` 44) .&. 262143) + base)
          pokeByteOff o 28 (fromIntegral (((w1 `unsafeShiftR` 62) .|. (w2 `unsafeShiftL` 2)) .&. 262143) + base)
          pokeByteOff o 32 (fromIntegral ((w2 `unsafeShiftR` 16) .&. 262143) + base)
          pokeByteOff o 36 (fromIntegral ((w2 `unsafeShiftR` 34) .&. 262143) + base)
          pokeByteOff o 40 (fromIntegral (((w2 `unsafeShiftR` 52) .|. (w3 `unsafeShiftL` 12)) .&. 262143) + base)
          pokeByteOff o 44 (fromIntegral ((w3 `unsafeShiftR` 6) .&. 262143) + base)
          pokeByteOff o 48 (fromIntegral ((w3 `unsafeShiftR` 24) .&. 262143) + base)
          pokeByteOff o 52 (fromIntegral ((w3 `unsafeShiftR` 42) .&. 262143) + base)
          pokeByteOff o 56 (fromIntegral (((w3 `unsafeShiftR` 60) .|. (w4 `unsafeShiftL` 4)) .&. 262143) + base)
          pokeByteOff o 60 (fromIntegral ((w4 `unsafeShiftR` 14) .&. 262143) + base)
          pokeByteOff o 64 (fromIntegral ((w4 `unsafeShiftR` 32) .&. 262143) + base)
          pokeByteOff o 68 (fromIntegral (((w4 `unsafeShiftR` 50) .|. (w5 `unsafeShiftL` 14)) .&. 262143) + base)
          pokeByteOff o 72 (fromIntegral ((w5 `unsafeShiftR` 4) .&. 262143) + base)
          pokeByteOff o 76 (fromIntegral ((w5 `unsafeShiftR` 22) .&. 262143) + base)
          pokeByteOff o 80 (fromIntegral ((w5 `unsafeShiftR` 40) .&. 262143) + base)
          pokeByteOff o 84 (fromIntegral (((w5 `unsafeShiftR` 58) .|. (w6 `unsafeShiftL` 6)) .&. 262143) + base)
          pokeByteOff o 88 (fromIntegral ((w6 `unsafeShiftR` 12) .&. 262143) + base)
          pokeByteOff o 92 (fromIntegral ((w6 `unsafeShiftR` 30) .&. 262143) + base)
          pokeByteOff o 96 (fromIntegral (((w6 `unsafeShiftR` 48) .|. (w7 `unsafeShiftL` 16)) .&. 262143) + base)
          pokeByteOff o 100 (fromIntegral ((w7 `unsafeShiftR` 2) .&. 262143) + base)
          pokeByteOff o 104 (fromIntegral ((w7 `unsafeShiftR` 20) .&. 262143) + base)
          pokeByteOff o 108 (fromIntegral ((w7 `unsafeShiftR` 38) .&. 262143) + base)
          pokeByteOff o 112 (fromIntegral (((w7 `unsafeShiftR` 56) .|. (w8 `unsafeShiftL` 8)) .&. 262143) + base)
          pokeByteOff o 116 (fromIntegral ((w8 `unsafeShiftR` 10) .&. 262143) + base)
          pokeByteOff o 120 (fromIntegral ((w8 `unsafeShiftR` 28) .&. 262143) + base)
          pokeByteOff o 124 (fromIntegral ((w8 `unsafeShiftR` 46) .&. 262143) + base)
          pokeByteOff o 128 (fromIntegral (w9 .&. 262143) + base)
          pokeByteOff o 132 (fromIntegral ((w9 `unsafeShiftR` 18) .&. 262143) + base)
          pokeByteOff o 136 (fromIntegral ((w9 `unsafeShiftR` 36) .&. 262143) + base)
          pokeByteOff o 140 (fromIntegral (((w9 `unsafeShiftR` 54) .|. (w10 `unsafeShiftL` 10)) .&. 262143) + base)
          pokeByteOff o 144 (fromIntegral ((w10 `unsafeShiftR` 8) .&. 262143) + base)
          pokeByteOff o 148 (fromIntegral ((w10 `unsafeShiftR` 26) .&. 262143) + base)
          pokeByteOff o 152 (fromIntegral ((w10 `unsafeShiftR` 44) .&. 262143) + base)
          pokeByteOff o 156 (fromIntegral (((w10 `unsafeShiftR` 62) .|. (w11 `unsafeShiftL` 2)) .&. 262143) + base)
          pokeByteOff o 160 (fromIntegral ((w11 `unsafeShiftR` 16) .&. 262143) + base)
          pokeByteOff o 164 (fromIntegral ((w11 `unsafeShiftR` 34) .&. 262143) + base)
          pokeByteOff o 168 (fromIntegral (((w11 `unsafeShiftR` 52) .|. (w12 `unsafeShiftL` 12)) .&. 262143) + base)
          pokeByteOff o 172 (fromIntegral ((w12 `unsafeShiftR` 6) .&. 262143) + base)
          pokeByteOff o 176 (fromIntegral ((w12 `unsafeShiftR` 24) .&. 262143) + base)
          pokeByteOff o 180 (fromIntegral ((w12 `unsafeShiftR` 42) .&. 262143) + base)
          pokeByteOff o 184 (fromIntegral (((w12 `unsafeShiftR` 60) .|. (w13 `unsafeShiftL` 4)) .&. 262143) + base)
          pokeByteOff o 188 (fromIntegral ((w13 `unsafeShiftR` 14) .&. 262143) + base)
          pokeByteOff o 192 (fromIntegral ((w13 `unsafeShiftR` 32) .&. 262143) + base)
          pokeByteOff o 196 (fromIntegral (((w13 `unsafeShiftR` 50) .|. (w14 `unsafeShiftL` 14)) .&. 262143) + base)
          pokeByteOff o 200 (fromIntegral ((w14 `unsafeShiftR` 4) .&. 262143) + base)
          pokeByteOff o 204 (fromIntegral ((w14 `unsafeShiftR` 22) .&. 262143) + base)
          pokeByteOff o 208 (fromIntegral ((w14 `unsafeShiftR` 40) .&. 262143) + base)
          pokeByteOff o 212 (fromIntegral (((w14 `unsafeShiftR` 58) .|. (w15 `unsafeShiftL` 6)) .&. 262143) + base)
          pokeByteOff o 216 (fromIntegral ((w15 `unsafeShiftR` 12) .&. 262143) + base)
          pokeByteOff o 220 (fromIntegral ((w15 `unsafeShiftR` 30) .&. 262143) + base)
          pokeByteOff o 224 (fromIntegral (((w15 `unsafeShiftR` 48) .|. (w16 `unsafeShiftL` 16)) .&. 262143) + base)
          pokeByteOff o 228 (fromIntegral ((w16 `unsafeShiftR` 2) .&. 262143) + base)
          pokeByteOff o 232 (fromIntegral ((w16 `unsafeShiftR` 20) .&. 262143) + base)
          pokeByteOff o 236 (fromIntegral ((w16 `unsafeShiftR` 38) .&. 262143) + base)
          pokeByteOff o 240 (fromIntegral (((w16 `unsafeShiftR` 56) .|. (w17 `unsafeShiftL` 8)) .&. 262143) + base)
          pokeByteOff o 244 (fromIntegral ((w17 `unsafeShiftR` 10) .&. 262143) + base)
          pokeByteOff o 248 (fromIntegral ((w17 `unsafeShiftR` 28) .&. 262143) + base)
          pokeByteOff o 252 (fromIntegral ((w17 `unsafeShiftR` 46) .&. 262143) + base)
          go (i `plusPtr` 144) (o `plusPtr` 256) (g + 64)

unpack19 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack19 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          w5 <- peekByteOff i 40 :: IO Word64
          w6 <- peekByteOff i 48 :: IO Word64
          w7 <- peekByteOff i 56 :: IO Word64
          w8 <- peekByteOff i 64 :: IO Word64
          w9 <- peekByteOff i 72 :: IO Word64
          w10 <- peekByteOff i 80 :: IO Word64
          w11 <- peekByteOff i 88 :: IO Word64
          w12 <- peekByteOff i 96 :: IO Word64
          w13 <- peekByteOff i 104 :: IO Word64
          w14 <- peekByteOff i 112 :: IO Word64
          w15 <- peekByteOff i 120 :: IO Word64
          w16 <- peekByteOff i 128 :: IO Word64
          w17 <- peekByteOff i 136 :: IO Word64
          w18 <- peekByteOff i 144 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 524287) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 19) .&. 524287) + base)
          pokeByteOff o 8 (fromIntegral ((w0 `unsafeShiftR` 38) .&. 524287) + base)
          pokeByteOff o 12 (fromIntegral (((w0 `unsafeShiftR` 57) .|. (w1 `unsafeShiftL` 7)) .&. 524287) + base)
          pokeByteOff o 16 (fromIntegral ((w1 `unsafeShiftR` 12) .&. 524287) + base)
          pokeByteOff o 20 (fromIntegral ((w1 `unsafeShiftR` 31) .&. 524287) + base)
          pokeByteOff o 24 (fromIntegral (((w1 `unsafeShiftR` 50) .|. (w2 `unsafeShiftL` 14)) .&. 524287) + base)
          pokeByteOff o 28 (fromIntegral ((w2 `unsafeShiftR` 5) .&. 524287) + base)
          pokeByteOff o 32 (fromIntegral ((w2 `unsafeShiftR` 24) .&. 524287) + base)
          pokeByteOff o 36 (fromIntegral ((w2 `unsafeShiftR` 43) .&. 524287) + base)
          pokeByteOff o 40 (fromIntegral (((w2 `unsafeShiftR` 62) .|. (w3 `unsafeShiftL` 2)) .&. 524287) + base)
          pokeByteOff o 44 (fromIntegral ((w3 `unsafeShiftR` 17) .&. 524287) + base)
          pokeByteOff o 48 (fromIntegral ((w3 `unsafeShiftR` 36) .&. 524287) + base)
          pokeByteOff o 52 (fromIntegral (((w3 `unsafeShiftR` 55) .|. (w4 `unsafeShiftL` 9)) .&. 524287) + base)
          pokeByteOff o 56 (fromIntegral ((w4 `unsafeShiftR` 10) .&. 524287) + base)
          pokeByteOff o 60 (fromIntegral ((w4 `unsafeShiftR` 29) .&. 524287) + base)
          pokeByteOff o 64 (fromIntegral (((w4 `unsafeShiftR` 48) .|. (w5 `unsafeShiftL` 16)) .&. 524287) + base)
          pokeByteOff o 68 (fromIntegral ((w5 `unsafeShiftR` 3) .&. 524287) + base)
          pokeByteOff o 72 (fromIntegral ((w5 `unsafeShiftR` 22) .&. 524287) + base)
          pokeByteOff o 76 (fromIntegral ((w5 `unsafeShiftR` 41) .&. 524287) + base)
          pokeByteOff o 80 (fromIntegral (((w5 `unsafeShiftR` 60) .|. (w6 `unsafeShiftL` 4)) .&. 524287) + base)
          pokeByteOff o 84 (fromIntegral ((w6 `unsafeShiftR` 15) .&. 524287) + base)
          pokeByteOff o 88 (fromIntegral ((w6 `unsafeShiftR` 34) .&. 524287) + base)
          pokeByteOff o 92 (fromIntegral (((w6 `unsafeShiftR` 53) .|. (w7 `unsafeShiftL` 11)) .&. 524287) + base)
          pokeByteOff o 96 (fromIntegral ((w7 `unsafeShiftR` 8) .&. 524287) + base)
          pokeByteOff o 100 (fromIntegral ((w7 `unsafeShiftR` 27) .&. 524287) + base)
          pokeByteOff o 104 (fromIntegral (((w7 `unsafeShiftR` 46) .|. (w8 `unsafeShiftL` 18)) .&. 524287) + base)
          pokeByteOff o 108 (fromIntegral ((w8 `unsafeShiftR` 1) .&. 524287) + base)
          pokeByteOff o 112 (fromIntegral ((w8 `unsafeShiftR` 20) .&. 524287) + base)
          pokeByteOff o 116 (fromIntegral ((w8 `unsafeShiftR` 39) .&. 524287) + base)
          pokeByteOff o 120 (fromIntegral (((w8 `unsafeShiftR` 58) .|. (w9 `unsafeShiftL` 6)) .&. 524287) + base)
          pokeByteOff o 124 (fromIntegral ((w9 `unsafeShiftR` 13) .&. 524287) + base)
          pokeByteOff o 128 (fromIntegral ((w9 `unsafeShiftR` 32) .&. 524287) + base)
          pokeByteOff o 132 (fromIntegral (((w9 `unsafeShiftR` 51) .|. (w10 `unsafeShiftL` 13)) .&. 524287) + base)
          pokeByteOff o 136 (fromIntegral ((w10 `unsafeShiftR` 6) .&. 524287) + base)
          pokeByteOff o 140 (fromIntegral ((w10 `unsafeShiftR` 25) .&. 524287) + base)
          pokeByteOff o 144 (fromIntegral ((w10 `unsafeShiftR` 44) .&. 524287) + base)
          pokeByteOff o 148 (fromIntegral (((w10 `unsafeShiftR` 63) .|. (w11 `unsafeShiftL` 1)) .&. 524287) + base)
          pokeByteOff o 152 (fromIntegral ((w11 `unsafeShiftR` 18) .&. 524287) + base)
          pokeByteOff o 156 (fromIntegral ((w11 `unsafeShiftR` 37) .&. 524287) + base)
          pokeByteOff o 160 (fromIntegral (((w11 `unsafeShiftR` 56) .|. (w12 `unsafeShiftL` 8)) .&. 524287) + base)
          pokeByteOff o 164 (fromIntegral ((w12 `unsafeShiftR` 11) .&. 524287) + base)
          pokeByteOff o 168 (fromIntegral ((w12 `unsafeShiftR` 30) .&. 524287) + base)
          pokeByteOff o 172 (fromIntegral (((w12 `unsafeShiftR` 49) .|. (w13 `unsafeShiftL` 15)) .&. 524287) + base)
          pokeByteOff o 176 (fromIntegral ((w13 `unsafeShiftR` 4) .&. 524287) + base)
          pokeByteOff o 180 (fromIntegral ((w13 `unsafeShiftR` 23) .&. 524287) + base)
          pokeByteOff o 184 (fromIntegral ((w13 `unsafeShiftR` 42) .&. 524287) + base)
          pokeByteOff o 188 (fromIntegral (((w13 `unsafeShiftR` 61) .|. (w14 `unsafeShiftL` 3)) .&. 524287) + base)
          pokeByteOff o 192 (fromIntegral ((w14 `unsafeShiftR` 16) .&. 524287) + base)
          pokeByteOff o 196 (fromIntegral ((w14 `unsafeShiftR` 35) .&. 524287) + base)
          pokeByteOff o 200 (fromIntegral (((w14 `unsafeShiftR` 54) .|. (w15 `unsafeShiftL` 10)) .&. 524287) + base)
          pokeByteOff o 204 (fromIntegral ((w15 `unsafeShiftR` 9) .&. 524287) + base)
          pokeByteOff o 208 (fromIntegral ((w15 `unsafeShiftR` 28) .&. 524287) + base)
          pokeByteOff o 212 (fromIntegral (((w15 `unsafeShiftR` 47) .|. (w16 `unsafeShiftL` 17)) .&. 524287) + base)
          pokeByteOff o 216 (fromIntegral ((w16 `unsafeShiftR` 2) .&. 524287) + base)
          pokeByteOff o 220 (fromIntegral ((w16 `unsafeShiftR` 21) .&. 524287) + base)
          pokeByteOff o 224 (fromIntegral ((w16 `unsafeShiftR` 40) .&. 524287) + base)
          pokeByteOff o 228 (fromIntegral (((w16 `unsafeShiftR` 59) .|. (w17 `unsafeShiftL` 5)) .&. 524287) + base)
          pokeByteOff o 232 (fromIntegral ((w17 `unsafeShiftR` 14) .&. 524287) + base)
          pokeByteOff o 236 (fromIntegral ((w17 `unsafeShiftR` 33) .&. 524287) + base)
          pokeByteOff o 240 (fromIntegral (((w17 `unsafeShiftR` 52) .|. (w18 `unsafeShiftL` 12)) .&. 524287) + base)
          pokeByteOff o 244 (fromIntegral ((w18 `unsafeShiftR` 7) .&. 524287) + base)
          pokeByteOff o 248 (fromIntegral ((w18 `unsafeShiftR` 26) .&. 524287) + base)
          pokeByteOff o 252 (fromIntegral ((w18 `unsafeShiftR` 45) .&. 524287) + base)
          go (i `plusPtr` 152) (o `plusPtr` 256) (g + 64)

unpack20 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack20 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          w5 <- peekByteOff i 40 :: IO Word64
          w6 <- peekByteOff i 48 :: IO Word64
          w7 <- peekByteOff i 56 :: IO Word64
          w8 <- peekByteOff i 64 :: IO Word64
          w9 <- peekByteOff i 72 :: IO Word64
          w10 <- peekByteOff i 80 :: IO Word64
          w11 <- peekByteOff i 88 :: IO Word64
          w12 <- peekByteOff i 96 :: IO Word64
          w13 <- peekByteOff i 104 :: IO Word64
          w14 <- peekByteOff i 112 :: IO Word64
          w15 <- peekByteOff i 120 :: IO Word64
          w16 <- peekByteOff i 128 :: IO Word64
          w17 <- peekByteOff i 136 :: IO Word64
          w18 <- peekByteOff i 144 :: IO Word64
          w19 <- peekByteOff i 152 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 1048575) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 20) .&. 1048575) + base)
          pokeByteOff o 8 (fromIntegral ((w0 `unsafeShiftR` 40) .&. 1048575) + base)
          pokeByteOff o 12 (fromIntegral (((w0 `unsafeShiftR` 60) .|. (w1 `unsafeShiftL` 4)) .&. 1048575) + base)
          pokeByteOff o 16 (fromIntegral ((w1 `unsafeShiftR` 16) .&. 1048575) + base)
          pokeByteOff o 20 (fromIntegral ((w1 `unsafeShiftR` 36) .&. 1048575) + base)
          pokeByteOff o 24 (fromIntegral (((w1 `unsafeShiftR` 56) .|. (w2 `unsafeShiftL` 8)) .&. 1048575) + base)
          pokeByteOff o 28 (fromIntegral ((w2 `unsafeShiftR` 12) .&. 1048575) + base)
          pokeByteOff o 32 (fromIntegral ((w2 `unsafeShiftR` 32) .&. 1048575) + base)
          pokeByteOff o 36 (fromIntegral (((w2 `unsafeShiftR` 52) .|. (w3 `unsafeShiftL` 12)) .&. 1048575) + base)
          pokeByteOff o 40 (fromIntegral ((w3 `unsafeShiftR` 8) .&. 1048575) + base)
          pokeByteOff o 44 (fromIntegral ((w3 `unsafeShiftR` 28) .&. 1048575) + base)
          pokeByteOff o 48 (fromIntegral (((w3 `unsafeShiftR` 48) .|. (w4 `unsafeShiftL` 16)) .&. 1048575) + base)
          pokeByteOff o 52 (fromIntegral ((w4 `unsafeShiftR` 4) .&. 1048575) + base)
          pokeByteOff o 56 (fromIntegral ((w4 `unsafeShiftR` 24) .&. 1048575) + base)
          pokeByteOff o 60 (fromIntegral ((w4 `unsafeShiftR` 44) .&. 1048575) + base)
          pokeByteOff o 64 (fromIntegral (w5 .&. 1048575) + base)
          pokeByteOff o 68 (fromIntegral ((w5 `unsafeShiftR` 20) .&. 1048575) + base)
          pokeByteOff o 72 (fromIntegral ((w5 `unsafeShiftR` 40) .&. 1048575) + base)
          pokeByteOff o 76 (fromIntegral (((w5 `unsafeShiftR` 60) .|. (w6 `unsafeShiftL` 4)) .&. 1048575) + base)
          pokeByteOff o 80 (fromIntegral ((w6 `unsafeShiftR` 16) .&. 1048575) + base)
          pokeByteOff o 84 (fromIntegral ((w6 `unsafeShiftR` 36) .&. 1048575) + base)
          pokeByteOff o 88 (fromIntegral (((w6 `unsafeShiftR` 56) .|. (w7 `unsafeShiftL` 8)) .&. 1048575) + base)
          pokeByteOff o 92 (fromIntegral ((w7 `unsafeShiftR` 12) .&. 1048575) + base)
          pokeByteOff o 96 (fromIntegral ((w7 `unsafeShiftR` 32) .&. 1048575) + base)
          pokeByteOff o 100 (fromIntegral (((w7 `unsafeShiftR` 52) .|. (w8 `unsafeShiftL` 12)) .&. 1048575) + base)
          pokeByteOff o 104 (fromIntegral ((w8 `unsafeShiftR` 8) .&. 1048575) + base)
          pokeByteOff o 108 (fromIntegral ((w8 `unsafeShiftR` 28) .&. 1048575) + base)
          pokeByteOff o 112 (fromIntegral (((w8 `unsafeShiftR` 48) .|. (w9 `unsafeShiftL` 16)) .&. 1048575) + base)
          pokeByteOff o 116 (fromIntegral ((w9 `unsafeShiftR` 4) .&. 1048575) + base)
          pokeByteOff o 120 (fromIntegral ((w9 `unsafeShiftR` 24) .&. 1048575) + base)
          pokeByteOff o 124 (fromIntegral ((w9 `unsafeShiftR` 44) .&. 1048575) + base)
          pokeByteOff o 128 (fromIntegral (w10 .&. 1048575) + base)
          pokeByteOff o 132 (fromIntegral ((w10 `unsafeShiftR` 20) .&. 1048575) + base)
          pokeByteOff o 136 (fromIntegral ((w10 `unsafeShiftR` 40) .&. 1048575) + base)
          pokeByteOff o 140 (fromIntegral (((w10 `unsafeShiftR` 60) .|. (w11 `unsafeShiftL` 4)) .&. 1048575) + base)
          pokeByteOff o 144 (fromIntegral ((w11 `unsafeShiftR` 16) .&. 1048575) + base)
          pokeByteOff o 148 (fromIntegral ((w11 `unsafeShiftR` 36) .&. 1048575) + base)
          pokeByteOff o 152 (fromIntegral (((w11 `unsafeShiftR` 56) .|. (w12 `unsafeShiftL` 8)) .&. 1048575) + base)
          pokeByteOff o 156 (fromIntegral ((w12 `unsafeShiftR` 12) .&. 1048575) + base)
          pokeByteOff o 160 (fromIntegral ((w12 `unsafeShiftR` 32) .&. 1048575) + base)
          pokeByteOff o 164 (fromIntegral (((w12 `unsafeShiftR` 52) .|. (w13 `unsafeShiftL` 12)) .&. 1048575) + base)
          pokeByteOff o 168 (fromIntegral ((w13 `unsafeShiftR` 8) .&. 1048575) + base)
          pokeByteOff o 172 (fromIntegral ((w13 `unsafeShiftR` 28) .&. 1048575) + base)
          pokeByteOff o 176 (fromIntegral (((w13 `unsafeShiftR` 48) .|. (w14 `unsafeShiftL` 16)) .&. 1048575) + base)
          pokeByteOff o 180 (fromIntegral ((w14 `unsafeShiftR` 4) .&. 1048575) + base)
          pokeByteOff o 184 (fromIntegral ((w14 `unsafeShiftR` 24) .&. 1048575) + base)
          pokeByteOff o 188 (fromIntegral ((w14 `unsafeShiftR` 44) .&. 1048575) + base)
          pokeByteOff o 192 (fromIntegral (w15 .&. 1048575) + base)
          pokeByteOff o 196 (fromIntegral ((w15 `unsafeShiftR` 20) .&. 1048575) + base)
          pokeByteOff o 200 (fromIntegral ((w15 `unsafeShiftR` 40) .&. 1048575) + base)
          pokeByteOff o 204 (fromIntegral (((w15 `unsafeShiftR` 60) .|. (w16 `unsafeShiftL` 4)) .&. 1048575) + base)
          pokeByteOff o 208 (fromIntegral ((w16 `unsafeShiftR` 16) .&. 1048575) + base)
          pokeByteOff o 212 (fromIntegral ((w16 `unsafeShiftR` 36) .&. 1048575) + base)
          pokeByteOff o 216 (fromIntegral (((w16 `unsafeShiftR` 56) .|. (w17 `unsafeShiftL` 8)) .&. 1048575) + base)
          pokeByteOff o 220 (fromIntegral ((w17 `unsafeShiftR` 12) .&. 1048575) + base)
          pokeByteOff o 224 (fromIntegral ((w17 `unsafeShiftR` 32) .&. 1048575) + base)
          pokeByteOff o 228 (fromIntegral (((w17 `unsafeShiftR` 52) .|. (w18 `unsafeShiftL` 12)) .&. 1048575) + base)
          pokeByteOff o 232 (fromIntegral ((w18 `unsafeShiftR` 8) .&. 1048575) + base)
          pokeByteOff o 236 (fromIntegral ((w18 `unsafeShiftR` 28) .&. 1048575) + base)
          pokeByteOff o 240 (fromIntegral (((w18 `unsafeShiftR` 48) .|. (w19 `unsafeShiftL` 16)) .&. 1048575) + base)
          pokeByteOff o 244 (fromIntegral ((w19 `unsafeShiftR` 4) .&. 1048575) + base)
          pokeByteOff o 248 (fromIntegral ((w19 `unsafeShiftR` 24) .&. 1048575) + base)
          pokeByteOff o 252 (fromIntegral ((w19 `unsafeShiftR` 44) .&. 1048575) + base)
          go (i `plusPtr` 160) (o `plusPtr` 256) (g + 64)

unpack21 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack21 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          w5 <- peekByteOff i 40 :: IO Word64
          w6 <- peekByteOff i 48 :: IO Word64
          w7 <- peekByteOff i 56 :: IO Word64
          w8 <- peekByteOff i 64 :: IO Word64
          w9 <- peekByteOff i 72 :: IO Word64
          w10 <- peekByteOff i 80 :: IO Word64
          w11 <- peekByteOff i 88 :: IO Word64
          w12 <- peekByteOff i 96 :: IO Word64
          w13 <- peekByteOff i 104 :: IO Word64
          w14 <- peekByteOff i 112 :: IO Word64
          w15 <- peekByteOff i 120 :: IO Word64
          w16 <- peekByteOff i 128 :: IO Word64
          w17 <- peekByteOff i 136 :: IO Word64
          w18 <- peekByteOff i 144 :: IO Word64
          w19 <- peekByteOff i 152 :: IO Word64
          w20 <- peekByteOff i 160 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 2097151) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 21) .&. 2097151) + base)
          pokeByteOff o 8 (fromIntegral ((w0 `unsafeShiftR` 42) .&. 2097151) + base)
          pokeByteOff o 12 (fromIntegral (((w0 `unsafeShiftR` 63) .|. (w1 `unsafeShiftL` 1)) .&. 2097151) + base)
          pokeByteOff o 16 (fromIntegral ((w1 `unsafeShiftR` 20) .&. 2097151) + base)
          pokeByteOff o 20 (fromIntegral ((w1 `unsafeShiftR` 41) .&. 2097151) + base)
          pokeByteOff o 24 (fromIntegral (((w1 `unsafeShiftR` 62) .|. (w2 `unsafeShiftL` 2)) .&. 2097151) + base)
          pokeByteOff o 28 (fromIntegral ((w2 `unsafeShiftR` 19) .&. 2097151) + base)
          pokeByteOff o 32 (fromIntegral ((w2 `unsafeShiftR` 40) .&. 2097151) + base)
          pokeByteOff o 36 (fromIntegral (((w2 `unsafeShiftR` 61) .|. (w3 `unsafeShiftL` 3)) .&. 2097151) + base)
          pokeByteOff o 40 (fromIntegral ((w3 `unsafeShiftR` 18) .&. 2097151) + base)
          pokeByteOff o 44 (fromIntegral ((w3 `unsafeShiftR` 39) .&. 2097151) + base)
          pokeByteOff o 48 (fromIntegral (((w3 `unsafeShiftR` 60) .|. (w4 `unsafeShiftL` 4)) .&. 2097151) + base)
          pokeByteOff o 52 (fromIntegral ((w4 `unsafeShiftR` 17) .&. 2097151) + base)
          pokeByteOff o 56 (fromIntegral ((w4 `unsafeShiftR` 38) .&. 2097151) + base)
          pokeByteOff o 60 (fromIntegral (((w4 `unsafeShiftR` 59) .|. (w5 `unsafeShiftL` 5)) .&. 2097151) + base)
          pokeByteOff o 64 (fromIntegral ((w5 `unsafeShiftR` 16) .&. 2097151) + base)
          pokeByteOff o 68 (fromIntegral ((w5 `unsafeShiftR` 37) .&. 2097151) + base)
          pokeByteOff o 72 (fromIntegral (((w5 `unsafeShiftR` 58) .|. (w6 `unsafeShiftL` 6)) .&. 2097151) + base)
          pokeByteOff o 76 (fromIntegral ((w6 `unsafeShiftR` 15) .&. 2097151) + base)
          pokeByteOff o 80 (fromIntegral ((w6 `unsafeShiftR` 36) .&. 2097151) + base)
          pokeByteOff o 84 (fromIntegral (((w6 `unsafeShiftR` 57) .|. (w7 `unsafeShiftL` 7)) .&. 2097151) + base)
          pokeByteOff o 88 (fromIntegral ((w7 `unsafeShiftR` 14) .&. 2097151) + base)
          pokeByteOff o 92 (fromIntegral ((w7 `unsafeShiftR` 35) .&. 2097151) + base)
          pokeByteOff o 96 (fromIntegral (((w7 `unsafeShiftR` 56) .|. (w8 `unsafeShiftL` 8)) .&. 2097151) + base)
          pokeByteOff o 100 (fromIntegral ((w8 `unsafeShiftR` 13) .&. 2097151) + base)
          pokeByteOff o 104 (fromIntegral ((w8 `unsafeShiftR` 34) .&. 2097151) + base)
          pokeByteOff o 108 (fromIntegral (((w8 `unsafeShiftR` 55) .|. (w9 `unsafeShiftL` 9)) .&. 2097151) + base)
          pokeByteOff o 112 (fromIntegral ((w9 `unsafeShiftR` 12) .&. 2097151) + base)
          pokeByteOff o 116 (fromIntegral ((w9 `unsafeShiftR` 33) .&. 2097151) + base)
          pokeByteOff o 120 (fromIntegral (((w9 `unsafeShiftR` 54) .|. (w10 `unsafeShiftL` 10)) .&. 2097151) + base)
          pokeByteOff o 124 (fromIntegral ((w10 `unsafeShiftR` 11) .&. 2097151) + base)
          pokeByteOff o 128 (fromIntegral ((w10 `unsafeShiftR` 32) .&. 2097151) + base)
          pokeByteOff o 132 (fromIntegral (((w10 `unsafeShiftR` 53) .|. (w11 `unsafeShiftL` 11)) .&. 2097151) + base)
          pokeByteOff o 136 (fromIntegral ((w11 `unsafeShiftR` 10) .&. 2097151) + base)
          pokeByteOff o 140 (fromIntegral ((w11 `unsafeShiftR` 31) .&. 2097151) + base)
          pokeByteOff o 144 (fromIntegral (((w11 `unsafeShiftR` 52) .|. (w12 `unsafeShiftL` 12)) .&. 2097151) + base)
          pokeByteOff o 148 (fromIntegral ((w12 `unsafeShiftR` 9) .&. 2097151) + base)
          pokeByteOff o 152 (fromIntegral ((w12 `unsafeShiftR` 30) .&. 2097151) + base)
          pokeByteOff o 156 (fromIntegral (((w12 `unsafeShiftR` 51) .|. (w13 `unsafeShiftL` 13)) .&. 2097151) + base)
          pokeByteOff o 160 (fromIntegral ((w13 `unsafeShiftR` 8) .&. 2097151) + base)
          pokeByteOff o 164 (fromIntegral ((w13 `unsafeShiftR` 29) .&. 2097151) + base)
          pokeByteOff o 168 (fromIntegral (((w13 `unsafeShiftR` 50) .|. (w14 `unsafeShiftL` 14)) .&. 2097151) + base)
          pokeByteOff o 172 (fromIntegral ((w14 `unsafeShiftR` 7) .&. 2097151) + base)
          pokeByteOff o 176 (fromIntegral ((w14 `unsafeShiftR` 28) .&. 2097151) + base)
          pokeByteOff o 180 (fromIntegral (((w14 `unsafeShiftR` 49) .|. (w15 `unsafeShiftL` 15)) .&. 2097151) + base)
          pokeByteOff o 184 (fromIntegral ((w15 `unsafeShiftR` 6) .&. 2097151) + base)
          pokeByteOff o 188 (fromIntegral ((w15 `unsafeShiftR` 27) .&. 2097151) + base)
          pokeByteOff o 192 (fromIntegral (((w15 `unsafeShiftR` 48) .|. (w16 `unsafeShiftL` 16)) .&. 2097151) + base)
          pokeByteOff o 196 (fromIntegral ((w16 `unsafeShiftR` 5) .&. 2097151) + base)
          pokeByteOff o 200 (fromIntegral ((w16 `unsafeShiftR` 26) .&. 2097151) + base)
          pokeByteOff o 204 (fromIntegral (((w16 `unsafeShiftR` 47) .|. (w17 `unsafeShiftL` 17)) .&. 2097151) + base)
          pokeByteOff o 208 (fromIntegral ((w17 `unsafeShiftR` 4) .&. 2097151) + base)
          pokeByteOff o 212 (fromIntegral ((w17 `unsafeShiftR` 25) .&. 2097151) + base)
          pokeByteOff o 216 (fromIntegral (((w17 `unsafeShiftR` 46) .|. (w18 `unsafeShiftL` 18)) .&. 2097151) + base)
          pokeByteOff o 220 (fromIntegral ((w18 `unsafeShiftR` 3) .&. 2097151) + base)
          pokeByteOff o 224 (fromIntegral ((w18 `unsafeShiftR` 24) .&. 2097151) + base)
          pokeByteOff o 228 (fromIntegral (((w18 `unsafeShiftR` 45) .|. (w19 `unsafeShiftL` 19)) .&. 2097151) + base)
          pokeByteOff o 232 (fromIntegral ((w19 `unsafeShiftR` 2) .&. 2097151) + base)
          pokeByteOff o 236 (fromIntegral ((w19 `unsafeShiftR` 23) .&. 2097151) + base)
          pokeByteOff o 240 (fromIntegral (((w19 `unsafeShiftR` 44) .|. (w20 `unsafeShiftL` 20)) .&. 2097151) + base)
          pokeByteOff o 244 (fromIntegral ((w20 `unsafeShiftR` 1) .&. 2097151) + base)
          pokeByteOff o 248 (fromIntegral ((w20 `unsafeShiftR` 22) .&. 2097151) + base)
          pokeByteOff o 252 (fromIntegral ((w20 `unsafeShiftR` 43) .&. 2097151) + base)
          go (i `plusPtr` 168) (o `plusPtr` 256) (g + 64)

unpack22 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack22 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          w5 <- peekByteOff i 40 :: IO Word64
          w6 <- peekByteOff i 48 :: IO Word64
          w7 <- peekByteOff i 56 :: IO Word64
          w8 <- peekByteOff i 64 :: IO Word64
          w9 <- peekByteOff i 72 :: IO Word64
          w10 <- peekByteOff i 80 :: IO Word64
          w11 <- peekByteOff i 88 :: IO Word64
          w12 <- peekByteOff i 96 :: IO Word64
          w13 <- peekByteOff i 104 :: IO Word64
          w14 <- peekByteOff i 112 :: IO Word64
          w15 <- peekByteOff i 120 :: IO Word64
          w16 <- peekByteOff i 128 :: IO Word64
          w17 <- peekByteOff i 136 :: IO Word64
          w18 <- peekByteOff i 144 :: IO Word64
          w19 <- peekByteOff i 152 :: IO Word64
          w20 <- peekByteOff i 160 :: IO Word64
          w21 <- peekByteOff i 168 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 4194303) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 22) .&. 4194303) + base)
          pokeByteOff o 8 (fromIntegral (((w0 `unsafeShiftR` 44) .|. (w1 `unsafeShiftL` 20)) .&. 4194303) + base)
          pokeByteOff o 12 (fromIntegral ((w1 `unsafeShiftR` 2) .&. 4194303) + base)
          pokeByteOff o 16 (fromIntegral ((w1 `unsafeShiftR` 24) .&. 4194303) + base)
          pokeByteOff o 20 (fromIntegral (((w1 `unsafeShiftR` 46) .|. (w2 `unsafeShiftL` 18)) .&. 4194303) + base)
          pokeByteOff o 24 (fromIntegral ((w2 `unsafeShiftR` 4) .&. 4194303) + base)
          pokeByteOff o 28 (fromIntegral ((w2 `unsafeShiftR` 26) .&. 4194303) + base)
          pokeByteOff o 32 (fromIntegral (((w2 `unsafeShiftR` 48) .|. (w3 `unsafeShiftL` 16)) .&. 4194303) + base)
          pokeByteOff o 36 (fromIntegral ((w3 `unsafeShiftR` 6) .&. 4194303) + base)
          pokeByteOff o 40 (fromIntegral ((w3 `unsafeShiftR` 28) .&. 4194303) + base)
          pokeByteOff o 44 (fromIntegral (((w3 `unsafeShiftR` 50) .|. (w4 `unsafeShiftL` 14)) .&. 4194303) + base)
          pokeByteOff o 48 (fromIntegral ((w4 `unsafeShiftR` 8) .&. 4194303) + base)
          pokeByteOff o 52 (fromIntegral ((w4 `unsafeShiftR` 30) .&. 4194303) + base)
          pokeByteOff o 56 (fromIntegral (((w4 `unsafeShiftR` 52) .|. (w5 `unsafeShiftL` 12)) .&. 4194303) + base)
          pokeByteOff o 60 (fromIntegral ((w5 `unsafeShiftR` 10) .&. 4194303) + base)
          pokeByteOff o 64 (fromIntegral ((w5 `unsafeShiftR` 32) .&. 4194303) + base)
          pokeByteOff o 68 (fromIntegral (((w5 `unsafeShiftR` 54) .|. (w6 `unsafeShiftL` 10)) .&. 4194303) + base)
          pokeByteOff o 72 (fromIntegral ((w6 `unsafeShiftR` 12) .&. 4194303) + base)
          pokeByteOff o 76 (fromIntegral ((w6 `unsafeShiftR` 34) .&. 4194303) + base)
          pokeByteOff o 80 (fromIntegral (((w6 `unsafeShiftR` 56) .|. (w7 `unsafeShiftL` 8)) .&. 4194303) + base)
          pokeByteOff o 84 (fromIntegral ((w7 `unsafeShiftR` 14) .&. 4194303) + base)
          pokeByteOff o 88 (fromIntegral ((w7 `unsafeShiftR` 36) .&. 4194303) + base)
          pokeByteOff o 92 (fromIntegral (((w7 `unsafeShiftR` 58) .|. (w8 `unsafeShiftL` 6)) .&. 4194303) + base)
          pokeByteOff o 96 (fromIntegral ((w8 `unsafeShiftR` 16) .&. 4194303) + base)
          pokeByteOff o 100 (fromIntegral ((w8 `unsafeShiftR` 38) .&. 4194303) + base)
          pokeByteOff o 104 (fromIntegral (((w8 `unsafeShiftR` 60) .|. (w9 `unsafeShiftL` 4)) .&. 4194303) + base)
          pokeByteOff o 108 (fromIntegral ((w9 `unsafeShiftR` 18) .&. 4194303) + base)
          pokeByteOff o 112 (fromIntegral ((w9 `unsafeShiftR` 40) .&. 4194303) + base)
          pokeByteOff o 116 (fromIntegral (((w9 `unsafeShiftR` 62) .|. (w10 `unsafeShiftL` 2)) .&. 4194303) + base)
          pokeByteOff o 120 (fromIntegral ((w10 `unsafeShiftR` 20) .&. 4194303) + base)
          pokeByteOff o 124 (fromIntegral ((w10 `unsafeShiftR` 42) .&. 4194303) + base)
          pokeByteOff o 128 (fromIntegral (w11 .&. 4194303) + base)
          pokeByteOff o 132 (fromIntegral ((w11 `unsafeShiftR` 22) .&. 4194303) + base)
          pokeByteOff o 136 (fromIntegral (((w11 `unsafeShiftR` 44) .|. (w12 `unsafeShiftL` 20)) .&. 4194303) + base)
          pokeByteOff o 140 (fromIntegral ((w12 `unsafeShiftR` 2) .&. 4194303) + base)
          pokeByteOff o 144 (fromIntegral ((w12 `unsafeShiftR` 24) .&. 4194303) + base)
          pokeByteOff o 148 (fromIntegral (((w12 `unsafeShiftR` 46) .|. (w13 `unsafeShiftL` 18)) .&. 4194303) + base)
          pokeByteOff o 152 (fromIntegral ((w13 `unsafeShiftR` 4) .&. 4194303) + base)
          pokeByteOff o 156 (fromIntegral ((w13 `unsafeShiftR` 26) .&. 4194303) + base)
          pokeByteOff o 160 (fromIntegral (((w13 `unsafeShiftR` 48) .|. (w14 `unsafeShiftL` 16)) .&. 4194303) + base)
          pokeByteOff o 164 (fromIntegral ((w14 `unsafeShiftR` 6) .&. 4194303) + base)
          pokeByteOff o 168 (fromIntegral ((w14 `unsafeShiftR` 28) .&. 4194303) + base)
          pokeByteOff o 172 (fromIntegral (((w14 `unsafeShiftR` 50) .|. (w15 `unsafeShiftL` 14)) .&. 4194303) + base)
          pokeByteOff o 176 (fromIntegral ((w15 `unsafeShiftR` 8) .&. 4194303) + base)
          pokeByteOff o 180 (fromIntegral ((w15 `unsafeShiftR` 30) .&. 4194303) + base)
          pokeByteOff o 184 (fromIntegral (((w15 `unsafeShiftR` 52) .|. (w16 `unsafeShiftL` 12)) .&. 4194303) + base)
          pokeByteOff o 188 (fromIntegral ((w16 `unsafeShiftR` 10) .&. 4194303) + base)
          pokeByteOff o 192 (fromIntegral ((w16 `unsafeShiftR` 32) .&. 4194303) + base)
          pokeByteOff o 196 (fromIntegral (((w16 `unsafeShiftR` 54) .|. (w17 `unsafeShiftL` 10)) .&. 4194303) + base)
          pokeByteOff o 200 (fromIntegral ((w17 `unsafeShiftR` 12) .&. 4194303) + base)
          pokeByteOff o 204 (fromIntegral ((w17 `unsafeShiftR` 34) .&. 4194303) + base)
          pokeByteOff o 208 (fromIntegral (((w17 `unsafeShiftR` 56) .|. (w18 `unsafeShiftL` 8)) .&. 4194303) + base)
          pokeByteOff o 212 (fromIntegral ((w18 `unsafeShiftR` 14) .&. 4194303) + base)
          pokeByteOff o 216 (fromIntegral ((w18 `unsafeShiftR` 36) .&. 4194303) + base)
          pokeByteOff o 220 (fromIntegral (((w18 `unsafeShiftR` 58) .|. (w19 `unsafeShiftL` 6)) .&. 4194303) + base)
          pokeByteOff o 224 (fromIntegral ((w19 `unsafeShiftR` 16) .&. 4194303) + base)
          pokeByteOff o 228 (fromIntegral ((w19 `unsafeShiftR` 38) .&. 4194303) + base)
          pokeByteOff o 232 (fromIntegral (((w19 `unsafeShiftR` 60) .|. (w20 `unsafeShiftL` 4)) .&. 4194303) + base)
          pokeByteOff o 236 (fromIntegral ((w20 `unsafeShiftR` 18) .&. 4194303) + base)
          pokeByteOff o 240 (fromIntegral ((w20 `unsafeShiftR` 40) .&. 4194303) + base)
          pokeByteOff o 244 (fromIntegral (((w20 `unsafeShiftR` 62) .|. (w21 `unsafeShiftL` 2)) .&. 4194303) + base)
          pokeByteOff o 248 (fromIntegral ((w21 `unsafeShiftR` 20) .&. 4194303) + base)
          pokeByteOff o 252 (fromIntegral ((w21 `unsafeShiftR` 42) .&. 4194303) + base)
          go (i `plusPtr` 176) (o `plusPtr` 256) (g + 64)

unpack23 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack23 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          w5 <- peekByteOff i 40 :: IO Word64
          w6 <- peekByteOff i 48 :: IO Word64
          w7 <- peekByteOff i 56 :: IO Word64
          w8 <- peekByteOff i 64 :: IO Word64
          w9 <- peekByteOff i 72 :: IO Word64
          w10 <- peekByteOff i 80 :: IO Word64
          w11 <- peekByteOff i 88 :: IO Word64
          w12 <- peekByteOff i 96 :: IO Word64
          w13 <- peekByteOff i 104 :: IO Word64
          w14 <- peekByteOff i 112 :: IO Word64
          w15 <- peekByteOff i 120 :: IO Word64
          w16 <- peekByteOff i 128 :: IO Word64
          w17 <- peekByteOff i 136 :: IO Word64
          w18 <- peekByteOff i 144 :: IO Word64
          w19 <- peekByteOff i 152 :: IO Word64
          w20 <- peekByteOff i 160 :: IO Word64
          w21 <- peekByteOff i 168 :: IO Word64
          w22 <- peekByteOff i 176 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 8388607) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 23) .&. 8388607) + base)
          pokeByteOff o 8 (fromIntegral (((w0 `unsafeShiftR` 46) .|. (w1 `unsafeShiftL` 18)) .&. 8388607) + base)
          pokeByteOff o 12 (fromIntegral ((w1 `unsafeShiftR` 5) .&. 8388607) + base)
          pokeByteOff o 16 (fromIntegral ((w1 `unsafeShiftR` 28) .&. 8388607) + base)
          pokeByteOff o 20 (fromIntegral (((w1 `unsafeShiftR` 51) .|. (w2 `unsafeShiftL` 13)) .&. 8388607) + base)
          pokeByteOff o 24 (fromIntegral ((w2 `unsafeShiftR` 10) .&. 8388607) + base)
          pokeByteOff o 28 (fromIntegral ((w2 `unsafeShiftR` 33) .&. 8388607) + base)
          pokeByteOff o 32 (fromIntegral (((w2 `unsafeShiftR` 56) .|. (w3 `unsafeShiftL` 8)) .&. 8388607) + base)
          pokeByteOff o 36 (fromIntegral ((w3 `unsafeShiftR` 15) .&. 8388607) + base)
          pokeByteOff o 40 (fromIntegral ((w3 `unsafeShiftR` 38) .&. 8388607) + base)
          pokeByteOff o 44 (fromIntegral (((w3 `unsafeShiftR` 61) .|. (w4 `unsafeShiftL` 3)) .&. 8388607) + base)
          pokeByteOff o 48 (fromIntegral ((w4 `unsafeShiftR` 20) .&. 8388607) + base)
          pokeByteOff o 52 (fromIntegral (((w4 `unsafeShiftR` 43) .|. (w5 `unsafeShiftL` 21)) .&. 8388607) + base)
          pokeByteOff o 56 (fromIntegral ((w5 `unsafeShiftR` 2) .&. 8388607) + base)
          pokeByteOff o 60 (fromIntegral ((w5 `unsafeShiftR` 25) .&. 8388607) + base)
          pokeByteOff o 64 (fromIntegral (((w5 `unsafeShiftR` 48) .|. (w6 `unsafeShiftL` 16)) .&. 8388607) + base)
          pokeByteOff o 68 (fromIntegral ((w6 `unsafeShiftR` 7) .&. 8388607) + base)
          pokeByteOff o 72 (fromIntegral ((w6 `unsafeShiftR` 30) .&. 8388607) + base)
          pokeByteOff o 76 (fromIntegral (((w6 `unsafeShiftR` 53) .|. (w7 `unsafeShiftL` 11)) .&. 8388607) + base)
          pokeByteOff o 80 (fromIntegral ((w7 `unsafeShiftR` 12) .&. 8388607) + base)
          pokeByteOff o 84 (fromIntegral ((w7 `unsafeShiftR` 35) .&. 8388607) + base)
          pokeByteOff o 88 (fromIntegral (((w7 `unsafeShiftR` 58) .|. (w8 `unsafeShiftL` 6)) .&. 8388607) + base)
          pokeByteOff o 92 (fromIntegral ((w8 `unsafeShiftR` 17) .&. 8388607) + base)
          pokeByteOff o 96 (fromIntegral ((w8 `unsafeShiftR` 40) .&. 8388607) + base)
          pokeByteOff o 100 (fromIntegral (((w8 `unsafeShiftR` 63) .|. (w9 `unsafeShiftL` 1)) .&. 8388607) + base)
          pokeByteOff o 104 (fromIntegral ((w9 `unsafeShiftR` 22) .&. 8388607) + base)
          pokeByteOff o 108 (fromIntegral (((w9 `unsafeShiftR` 45) .|. (w10 `unsafeShiftL` 19)) .&. 8388607) + base)
          pokeByteOff o 112 (fromIntegral ((w10 `unsafeShiftR` 4) .&. 8388607) + base)
          pokeByteOff o 116 (fromIntegral ((w10 `unsafeShiftR` 27) .&. 8388607) + base)
          pokeByteOff o 120 (fromIntegral (((w10 `unsafeShiftR` 50) .|. (w11 `unsafeShiftL` 14)) .&. 8388607) + base)
          pokeByteOff o 124 (fromIntegral ((w11 `unsafeShiftR` 9) .&. 8388607) + base)
          pokeByteOff o 128 (fromIntegral ((w11 `unsafeShiftR` 32) .&. 8388607) + base)
          pokeByteOff o 132 (fromIntegral (((w11 `unsafeShiftR` 55) .|. (w12 `unsafeShiftL` 9)) .&. 8388607) + base)
          pokeByteOff o 136 (fromIntegral ((w12 `unsafeShiftR` 14) .&. 8388607) + base)
          pokeByteOff o 140 (fromIntegral ((w12 `unsafeShiftR` 37) .&. 8388607) + base)
          pokeByteOff o 144 (fromIntegral (((w12 `unsafeShiftR` 60) .|. (w13 `unsafeShiftL` 4)) .&. 8388607) + base)
          pokeByteOff o 148 (fromIntegral ((w13 `unsafeShiftR` 19) .&. 8388607) + base)
          pokeByteOff o 152 (fromIntegral (((w13 `unsafeShiftR` 42) .|. (w14 `unsafeShiftL` 22)) .&. 8388607) + base)
          pokeByteOff o 156 (fromIntegral ((w14 `unsafeShiftR` 1) .&. 8388607) + base)
          pokeByteOff o 160 (fromIntegral ((w14 `unsafeShiftR` 24) .&. 8388607) + base)
          pokeByteOff o 164 (fromIntegral (((w14 `unsafeShiftR` 47) .|. (w15 `unsafeShiftL` 17)) .&. 8388607) + base)
          pokeByteOff o 168 (fromIntegral ((w15 `unsafeShiftR` 6) .&. 8388607) + base)
          pokeByteOff o 172 (fromIntegral ((w15 `unsafeShiftR` 29) .&. 8388607) + base)
          pokeByteOff o 176 (fromIntegral (((w15 `unsafeShiftR` 52) .|. (w16 `unsafeShiftL` 12)) .&. 8388607) + base)
          pokeByteOff o 180 (fromIntegral ((w16 `unsafeShiftR` 11) .&. 8388607) + base)
          pokeByteOff o 184 (fromIntegral ((w16 `unsafeShiftR` 34) .&. 8388607) + base)
          pokeByteOff o 188 (fromIntegral (((w16 `unsafeShiftR` 57) .|. (w17 `unsafeShiftL` 7)) .&. 8388607) + base)
          pokeByteOff o 192 (fromIntegral ((w17 `unsafeShiftR` 16) .&. 8388607) + base)
          pokeByteOff o 196 (fromIntegral ((w17 `unsafeShiftR` 39) .&. 8388607) + base)
          pokeByteOff o 200 (fromIntegral (((w17 `unsafeShiftR` 62) .|. (w18 `unsafeShiftL` 2)) .&. 8388607) + base)
          pokeByteOff o 204 (fromIntegral ((w18 `unsafeShiftR` 21) .&. 8388607) + base)
          pokeByteOff o 208 (fromIntegral (((w18 `unsafeShiftR` 44) .|. (w19 `unsafeShiftL` 20)) .&. 8388607) + base)
          pokeByteOff o 212 (fromIntegral ((w19 `unsafeShiftR` 3) .&. 8388607) + base)
          pokeByteOff o 216 (fromIntegral ((w19 `unsafeShiftR` 26) .&. 8388607) + base)
          pokeByteOff o 220 (fromIntegral (((w19 `unsafeShiftR` 49) .|. (w20 `unsafeShiftL` 15)) .&. 8388607) + base)
          pokeByteOff o 224 (fromIntegral ((w20 `unsafeShiftR` 8) .&. 8388607) + base)
          pokeByteOff o 228 (fromIntegral ((w20 `unsafeShiftR` 31) .&. 8388607) + base)
          pokeByteOff o 232 (fromIntegral (((w20 `unsafeShiftR` 54) .|. (w21 `unsafeShiftL` 10)) .&. 8388607) + base)
          pokeByteOff o 236 (fromIntegral ((w21 `unsafeShiftR` 13) .&. 8388607) + base)
          pokeByteOff o 240 (fromIntegral ((w21 `unsafeShiftR` 36) .&. 8388607) + base)
          pokeByteOff o 244 (fromIntegral (((w21 `unsafeShiftR` 59) .|. (w22 `unsafeShiftL` 5)) .&. 8388607) + base)
          pokeByteOff o 248 (fromIntegral ((w22 `unsafeShiftR` 18) .&. 8388607) + base)
          pokeByteOff o 252 (fromIntegral ((w22 `unsafeShiftR` 41) .&. 8388607) + base)
          go (i `plusPtr` 184) (o `plusPtr` 256) (g + 64)

unpack24 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack24 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          w5 <- peekByteOff i 40 :: IO Word64
          w6 <- peekByteOff i 48 :: IO Word64
          w7 <- peekByteOff i 56 :: IO Word64
          w8 <- peekByteOff i 64 :: IO Word64
          w9 <- peekByteOff i 72 :: IO Word64
          w10 <- peekByteOff i 80 :: IO Word64
          w11 <- peekByteOff i 88 :: IO Word64
          w12 <- peekByteOff i 96 :: IO Word64
          w13 <- peekByteOff i 104 :: IO Word64
          w14 <- peekByteOff i 112 :: IO Word64
          w15 <- peekByteOff i 120 :: IO Word64
          w16 <- peekByteOff i 128 :: IO Word64
          w17 <- peekByteOff i 136 :: IO Word64
          w18 <- peekByteOff i 144 :: IO Word64
          w19 <- peekByteOff i 152 :: IO Word64
          w20 <- peekByteOff i 160 :: IO Word64
          w21 <- peekByteOff i 168 :: IO Word64
          w22 <- peekByteOff i 176 :: IO Word64
          w23 <- peekByteOff i 184 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 16777215) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 24) .&. 16777215) + base)
          pokeByteOff o 8 (fromIntegral (((w0 `unsafeShiftR` 48) .|. (w1 `unsafeShiftL` 16)) .&. 16777215) + base)
          pokeByteOff o 12 (fromIntegral ((w1 `unsafeShiftR` 8) .&. 16777215) + base)
          pokeByteOff o 16 (fromIntegral ((w1 `unsafeShiftR` 32) .&. 16777215) + base)
          pokeByteOff o 20 (fromIntegral (((w1 `unsafeShiftR` 56) .|. (w2 `unsafeShiftL` 8)) .&. 16777215) + base)
          pokeByteOff o 24 (fromIntegral ((w2 `unsafeShiftR` 16) .&. 16777215) + base)
          pokeByteOff o 28 (fromIntegral ((w2 `unsafeShiftR` 40) .&. 16777215) + base)
          pokeByteOff o 32 (fromIntegral (w3 .&. 16777215) + base)
          pokeByteOff o 36 (fromIntegral ((w3 `unsafeShiftR` 24) .&. 16777215) + base)
          pokeByteOff o 40 (fromIntegral (((w3 `unsafeShiftR` 48) .|. (w4 `unsafeShiftL` 16)) .&. 16777215) + base)
          pokeByteOff o 44 (fromIntegral ((w4 `unsafeShiftR` 8) .&. 16777215) + base)
          pokeByteOff o 48 (fromIntegral ((w4 `unsafeShiftR` 32) .&. 16777215) + base)
          pokeByteOff o 52 (fromIntegral (((w4 `unsafeShiftR` 56) .|. (w5 `unsafeShiftL` 8)) .&. 16777215) + base)
          pokeByteOff o 56 (fromIntegral ((w5 `unsafeShiftR` 16) .&. 16777215) + base)
          pokeByteOff o 60 (fromIntegral ((w5 `unsafeShiftR` 40) .&. 16777215) + base)
          pokeByteOff o 64 (fromIntegral (w6 .&. 16777215) + base)
          pokeByteOff o 68 (fromIntegral ((w6 `unsafeShiftR` 24) .&. 16777215) + base)
          pokeByteOff o 72 (fromIntegral (((w6 `unsafeShiftR` 48) .|. (w7 `unsafeShiftL` 16)) .&. 16777215) + base)
          pokeByteOff o 76 (fromIntegral ((w7 `unsafeShiftR` 8) .&. 16777215) + base)
          pokeByteOff o 80 (fromIntegral ((w7 `unsafeShiftR` 32) .&. 16777215) + base)
          pokeByteOff o 84 (fromIntegral (((w7 `unsafeShiftR` 56) .|. (w8 `unsafeShiftL` 8)) .&. 16777215) + base)
          pokeByteOff o 88 (fromIntegral ((w8 `unsafeShiftR` 16) .&. 16777215) + base)
          pokeByteOff o 92 (fromIntegral ((w8 `unsafeShiftR` 40) .&. 16777215) + base)
          pokeByteOff o 96 (fromIntegral (w9 .&. 16777215) + base)
          pokeByteOff o 100 (fromIntegral ((w9 `unsafeShiftR` 24) .&. 16777215) + base)
          pokeByteOff o 104 (fromIntegral (((w9 `unsafeShiftR` 48) .|. (w10 `unsafeShiftL` 16)) .&. 16777215) + base)
          pokeByteOff o 108 (fromIntegral ((w10 `unsafeShiftR` 8) .&. 16777215) + base)
          pokeByteOff o 112 (fromIntegral ((w10 `unsafeShiftR` 32) .&. 16777215) + base)
          pokeByteOff o 116 (fromIntegral (((w10 `unsafeShiftR` 56) .|. (w11 `unsafeShiftL` 8)) .&. 16777215) + base)
          pokeByteOff o 120 (fromIntegral ((w11 `unsafeShiftR` 16) .&. 16777215) + base)
          pokeByteOff o 124 (fromIntegral ((w11 `unsafeShiftR` 40) .&. 16777215) + base)
          pokeByteOff o 128 (fromIntegral (w12 .&. 16777215) + base)
          pokeByteOff o 132 (fromIntegral ((w12 `unsafeShiftR` 24) .&. 16777215) + base)
          pokeByteOff o 136 (fromIntegral (((w12 `unsafeShiftR` 48) .|. (w13 `unsafeShiftL` 16)) .&. 16777215) + base)
          pokeByteOff o 140 (fromIntegral ((w13 `unsafeShiftR` 8) .&. 16777215) + base)
          pokeByteOff o 144 (fromIntegral ((w13 `unsafeShiftR` 32) .&. 16777215) + base)
          pokeByteOff o 148 (fromIntegral (((w13 `unsafeShiftR` 56) .|. (w14 `unsafeShiftL` 8)) .&. 16777215) + base)
          pokeByteOff o 152 (fromIntegral ((w14 `unsafeShiftR` 16) .&. 16777215) + base)
          pokeByteOff o 156 (fromIntegral ((w14 `unsafeShiftR` 40) .&. 16777215) + base)
          pokeByteOff o 160 (fromIntegral (w15 .&. 16777215) + base)
          pokeByteOff o 164 (fromIntegral ((w15 `unsafeShiftR` 24) .&. 16777215) + base)
          pokeByteOff o 168 (fromIntegral (((w15 `unsafeShiftR` 48) .|. (w16 `unsafeShiftL` 16)) .&. 16777215) + base)
          pokeByteOff o 172 (fromIntegral ((w16 `unsafeShiftR` 8) .&. 16777215) + base)
          pokeByteOff o 176 (fromIntegral ((w16 `unsafeShiftR` 32) .&. 16777215) + base)
          pokeByteOff o 180 (fromIntegral (((w16 `unsafeShiftR` 56) .|. (w17 `unsafeShiftL` 8)) .&. 16777215) + base)
          pokeByteOff o 184 (fromIntegral ((w17 `unsafeShiftR` 16) .&. 16777215) + base)
          pokeByteOff o 188 (fromIntegral ((w17 `unsafeShiftR` 40) .&. 16777215) + base)
          pokeByteOff o 192 (fromIntegral (w18 .&. 16777215) + base)
          pokeByteOff o 196 (fromIntegral ((w18 `unsafeShiftR` 24) .&. 16777215) + base)
          pokeByteOff o 200 (fromIntegral (((w18 `unsafeShiftR` 48) .|. (w19 `unsafeShiftL` 16)) .&. 16777215) + base)
          pokeByteOff o 204 (fromIntegral ((w19 `unsafeShiftR` 8) .&. 16777215) + base)
          pokeByteOff o 208 (fromIntegral ((w19 `unsafeShiftR` 32) .&. 16777215) + base)
          pokeByteOff o 212 (fromIntegral (((w19 `unsafeShiftR` 56) .|. (w20 `unsafeShiftL` 8)) .&. 16777215) + base)
          pokeByteOff o 216 (fromIntegral ((w20 `unsafeShiftR` 16) .&. 16777215) + base)
          pokeByteOff o 220 (fromIntegral ((w20 `unsafeShiftR` 40) .&. 16777215) + base)
          pokeByteOff o 224 (fromIntegral (w21 .&. 16777215) + base)
          pokeByteOff o 228 (fromIntegral ((w21 `unsafeShiftR` 24) .&. 16777215) + base)
          pokeByteOff o 232 (fromIntegral (((w21 `unsafeShiftR` 48) .|. (w22 `unsafeShiftL` 16)) .&. 16777215) + base)
          pokeByteOff o 236 (fromIntegral ((w22 `unsafeShiftR` 8) .&. 16777215) + base)
          pokeByteOff o 240 (fromIntegral ((w22 `unsafeShiftR` 32) .&. 16777215) + base)
          pokeByteOff o 244 (fromIntegral (((w22 `unsafeShiftR` 56) .|. (w23 `unsafeShiftL` 8)) .&. 16777215) + base)
          pokeByteOff o 248 (fromIntegral ((w23 `unsafeShiftR` 16) .&. 16777215) + base)
          pokeByteOff o 252 (fromIntegral ((w23 `unsafeShiftR` 40) .&. 16777215) + base)
          go (i `plusPtr` 192) (o `plusPtr` 256) (g + 64)

unpack25 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack25 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          w5 <- peekByteOff i 40 :: IO Word64
          w6 <- peekByteOff i 48 :: IO Word64
          w7 <- peekByteOff i 56 :: IO Word64
          w8 <- peekByteOff i 64 :: IO Word64
          w9 <- peekByteOff i 72 :: IO Word64
          w10 <- peekByteOff i 80 :: IO Word64
          w11 <- peekByteOff i 88 :: IO Word64
          w12 <- peekByteOff i 96 :: IO Word64
          w13 <- peekByteOff i 104 :: IO Word64
          w14 <- peekByteOff i 112 :: IO Word64
          w15 <- peekByteOff i 120 :: IO Word64
          w16 <- peekByteOff i 128 :: IO Word64
          w17 <- peekByteOff i 136 :: IO Word64
          w18 <- peekByteOff i 144 :: IO Word64
          w19 <- peekByteOff i 152 :: IO Word64
          w20 <- peekByteOff i 160 :: IO Word64
          w21 <- peekByteOff i 168 :: IO Word64
          w22 <- peekByteOff i 176 :: IO Word64
          w23 <- peekByteOff i 184 :: IO Word64
          w24 <- peekByteOff i 192 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 33554431) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 25) .&. 33554431) + base)
          pokeByteOff o 8 (fromIntegral (((w0 `unsafeShiftR` 50) .|. (w1 `unsafeShiftL` 14)) .&. 33554431) + base)
          pokeByteOff o 12 (fromIntegral ((w1 `unsafeShiftR` 11) .&. 33554431) + base)
          pokeByteOff o 16 (fromIntegral ((w1 `unsafeShiftR` 36) .&. 33554431) + base)
          pokeByteOff o 20 (fromIntegral (((w1 `unsafeShiftR` 61) .|. (w2 `unsafeShiftL` 3)) .&. 33554431) + base)
          pokeByteOff o 24 (fromIntegral ((w2 `unsafeShiftR` 22) .&. 33554431) + base)
          pokeByteOff o 28 (fromIntegral (((w2 `unsafeShiftR` 47) .|. (w3 `unsafeShiftL` 17)) .&. 33554431) + base)
          pokeByteOff o 32 (fromIntegral ((w3 `unsafeShiftR` 8) .&. 33554431) + base)
          pokeByteOff o 36 (fromIntegral ((w3 `unsafeShiftR` 33) .&. 33554431) + base)
          pokeByteOff o 40 (fromIntegral (((w3 `unsafeShiftR` 58) .|. (w4 `unsafeShiftL` 6)) .&. 33554431) + base)
          pokeByteOff o 44 (fromIntegral ((w4 `unsafeShiftR` 19) .&. 33554431) + base)
          pokeByteOff o 48 (fromIntegral (((w4 `unsafeShiftR` 44) .|. (w5 `unsafeShiftL` 20)) .&. 33554431) + base)
          pokeByteOff o 52 (fromIntegral ((w5 `unsafeShiftR` 5) .&. 33554431) + base)
          pokeByteOff o 56 (fromIntegral ((w5 `unsafeShiftR` 30) .&. 33554431) + base)
          pokeByteOff o 60 (fromIntegral (((w5 `unsafeShiftR` 55) .|. (w6 `unsafeShiftL` 9)) .&. 33554431) + base)
          pokeByteOff o 64 (fromIntegral ((w6 `unsafeShiftR` 16) .&. 33554431) + base)
          pokeByteOff o 68 (fromIntegral (((w6 `unsafeShiftR` 41) .|. (w7 `unsafeShiftL` 23)) .&. 33554431) + base)
          pokeByteOff o 72 (fromIntegral ((w7 `unsafeShiftR` 2) .&. 33554431) + base)
          pokeByteOff o 76 (fromIntegral ((w7 `unsafeShiftR` 27) .&. 33554431) + base)
          pokeByteOff o 80 (fromIntegral (((w7 `unsafeShiftR` 52) .|. (w8 `unsafeShiftL` 12)) .&. 33554431) + base)
          pokeByteOff o 84 (fromIntegral ((w8 `unsafeShiftR` 13) .&. 33554431) + base)
          pokeByteOff o 88 (fromIntegral ((w8 `unsafeShiftR` 38) .&. 33554431) + base)
          pokeByteOff o 92 (fromIntegral (((w8 `unsafeShiftR` 63) .|. (w9 `unsafeShiftL` 1)) .&. 33554431) + base)
          pokeByteOff o 96 (fromIntegral ((w9 `unsafeShiftR` 24) .&. 33554431) + base)
          pokeByteOff o 100 (fromIntegral (((w9 `unsafeShiftR` 49) .|. (w10 `unsafeShiftL` 15)) .&. 33554431) + base)
          pokeByteOff o 104 (fromIntegral ((w10 `unsafeShiftR` 10) .&. 33554431) + base)
          pokeByteOff o 108 (fromIntegral ((w10 `unsafeShiftR` 35) .&. 33554431) + base)
          pokeByteOff o 112 (fromIntegral (((w10 `unsafeShiftR` 60) .|. (w11 `unsafeShiftL` 4)) .&. 33554431) + base)
          pokeByteOff o 116 (fromIntegral ((w11 `unsafeShiftR` 21) .&. 33554431) + base)
          pokeByteOff o 120 (fromIntegral (((w11 `unsafeShiftR` 46) .|. (w12 `unsafeShiftL` 18)) .&. 33554431) + base)
          pokeByteOff o 124 (fromIntegral ((w12 `unsafeShiftR` 7) .&. 33554431) + base)
          pokeByteOff o 128 (fromIntegral ((w12 `unsafeShiftR` 32) .&. 33554431) + base)
          pokeByteOff o 132 (fromIntegral (((w12 `unsafeShiftR` 57) .|. (w13 `unsafeShiftL` 7)) .&. 33554431) + base)
          pokeByteOff o 136 (fromIntegral ((w13 `unsafeShiftR` 18) .&. 33554431) + base)
          pokeByteOff o 140 (fromIntegral (((w13 `unsafeShiftR` 43) .|. (w14 `unsafeShiftL` 21)) .&. 33554431) + base)
          pokeByteOff o 144 (fromIntegral ((w14 `unsafeShiftR` 4) .&. 33554431) + base)
          pokeByteOff o 148 (fromIntegral ((w14 `unsafeShiftR` 29) .&. 33554431) + base)
          pokeByteOff o 152 (fromIntegral (((w14 `unsafeShiftR` 54) .|. (w15 `unsafeShiftL` 10)) .&. 33554431) + base)
          pokeByteOff o 156 (fromIntegral ((w15 `unsafeShiftR` 15) .&. 33554431) + base)
          pokeByteOff o 160 (fromIntegral (((w15 `unsafeShiftR` 40) .|. (w16 `unsafeShiftL` 24)) .&. 33554431) + base)
          pokeByteOff o 164 (fromIntegral ((w16 `unsafeShiftR` 1) .&. 33554431) + base)
          pokeByteOff o 168 (fromIntegral ((w16 `unsafeShiftR` 26) .&. 33554431) + base)
          pokeByteOff o 172 (fromIntegral (((w16 `unsafeShiftR` 51) .|. (w17 `unsafeShiftL` 13)) .&. 33554431) + base)
          pokeByteOff o 176 (fromIntegral ((w17 `unsafeShiftR` 12) .&. 33554431) + base)
          pokeByteOff o 180 (fromIntegral ((w17 `unsafeShiftR` 37) .&. 33554431) + base)
          pokeByteOff o 184 (fromIntegral (((w17 `unsafeShiftR` 62) .|. (w18 `unsafeShiftL` 2)) .&. 33554431) + base)
          pokeByteOff o 188 (fromIntegral ((w18 `unsafeShiftR` 23) .&. 33554431) + base)
          pokeByteOff o 192 (fromIntegral (((w18 `unsafeShiftR` 48) .|. (w19 `unsafeShiftL` 16)) .&. 33554431) + base)
          pokeByteOff o 196 (fromIntegral ((w19 `unsafeShiftR` 9) .&. 33554431) + base)
          pokeByteOff o 200 (fromIntegral ((w19 `unsafeShiftR` 34) .&. 33554431) + base)
          pokeByteOff o 204 (fromIntegral (((w19 `unsafeShiftR` 59) .|. (w20 `unsafeShiftL` 5)) .&. 33554431) + base)
          pokeByteOff o 208 (fromIntegral ((w20 `unsafeShiftR` 20) .&. 33554431) + base)
          pokeByteOff o 212 (fromIntegral (((w20 `unsafeShiftR` 45) .|. (w21 `unsafeShiftL` 19)) .&. 33554431) + base)
          pokeByteOff o 216 (fromIntegral ((w21 `unsafeShiftR` 6) .&. 33554431) + base)
          pokeByteOff o 220 (fromIntegral ((w21 `unsafeShiftR` 31) .&. 33554431) + base)
          pokeByteOff o 224 (fromIntegral (((w21 `unsafeShiftR` 56) .|. (w22 `unsafeShiftL` 8)) .&. 33554431) + base)
          pokeByteOff o 228 (fromIntegral ((w22 `unsafeShiftR` 17) .&. 33554431) + base)
          pokeByteOff o 232 (fromIntegral (((w22 `unsafeShiftR` 42) .|. (w23 `unsafeShiftL` 22)) .&. 33554431) + base)
          pokeByteOff o 236 (fromIntegral ((w23 `unsafeShiftR` 3) .&. 33554431) + base)
          pokeByteOff o 240 (fromIntegral ((w23 `unsafeShiftR` 28) .&. 33554431) + base)
          pokeByteOff o 244 (fromIntegral (((w23 `unsafeShiftR` 53) .|. (w24 `unsafeShiftL` 11)) .&. 33554431) + base)
          pokeByteOff o 248 (fromIntegral ((w24 `unsafeShiftR` 14) .&. 33554431) + base)
          pokeByteOff o 252 (fromIntegral ((w24 `unsafeShiftR` 39) .&. 33554431) + base)
          go (i `plusPtr` 200) (o `plusPtr` 256) (g + 64)

unpack26 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack26 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          w5 <- peekByteOff i 40 :: IO Word64
          w6 <- peekByteOff i 48 :: IO Word64
          w7 <- peekByteOff i 56 :: IO Word64
          w8 <- peekByteOff i 64 :: IO Word64
          w9 <- peekByteOff i 72 :: IO Word64
          w10 <- peekByteOff i 80 :: IO Word64
          w11 <- peekByteOff i 88 :: IO Word64
          w12 <- peekByteOff i 96 :: IO Word64
          w13 <- peekByteOff i 104 :: IO Word64
          w14 <- peekByteOff i 112 :: IO Word64
          w15 <- peekByteOff i 120 :: IO Word64
          w16 <- peekByteOff i 128 :: IO Word64
          w17 <- peekByteOff i 136 :: IO Word64
          w18 <- peekByteOff i 144 :: IO Word64
          w19 <- peekByteOff i 152 :: IO Word64
          w20 <- peekByteOff i 160 :: IO Word64
          w21 <- peekByteOff i 168 :: IO Word64
          w22 <- peekByteOff i 176 :: IO Word64
          w23 <- peekByteOff i 184 :: IO Word64
          w24 <- peekByteOff i 192 :: IO Word64
          w25 <- peekByteOff i 200 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 67108863) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 26) .&. 67108863) + base)
          pokeByteOff o 8 (fromIntegral (((w0 `unsafeShiftR` 52) .|. (w1 `unsafeShiftL` 12)) .&. 67108863) + base)
          pokeByteOff o 12 (fromIntegral ((w1 `unsafeShiftR` 14) .&. 67108863) + base)
          pokeByteOff o 16 (fromIntegral (((w1 `unsafeShiftR` 40) .|. (w2 `unsafeShiftL` 24)) .&. 67108863) + base)
          pokeByteOff o 20 (fromIntegral ((w2 `unsafeShiftR` 2) .&. 67108863) + base)
          pokeByteOff o 24 (fromIntegral ((w2 `unsafeShiftR` 28) .&. 67108863) + base)
          pokeByteOff o 28 (fromIntegral (((w2 `unsafeShiftR` 54) .|. (w3 `unsafeShiftL` 10)) .&. 67108863) + base)
          pokeByteOff o 32 (fromIntegral ((w3 `unsafeShiftR` 16) .&. 67108863) + base)
          pokeByteOff o 36 (fromIntegral (((w3 `unsafeShiftR` 42) .|. (w4 `unsafeShiftL` 22)) .&. 67108863) + base)
          pokeByteOff o 40 (fromIntegral ((w4 `unsafeShiftR` 4) .&. 67108863) + base)
          pokeByteOff o 44 (fromIntegral ((w4 `unsafeShiftR` 30) .&. 67108863) + base)
          pokeByteOff o 48 (fromIntegral (((w4 `unsafeShiftR` 56) .|. (w5 `unsafeShiftL` 8)) .&. 67108863) + base)
          pokeByteOff o 52 (fromIntegral ((w5 `unsafeShiftR` 18) .&. 67108863) + base)
          pokeByteOff o 56 (fromIntegral (((w5 `unsafeShiftR` 44) .|. (w6 `unsafeShiftL` 20)) .&. 67108863) + base)
          pokeByteOff o 60 (fromIntegral ((w6 `unsafeShiftR` 6) .&. 67108863) + base)
          pokeByteOff o 64 (fromIntegral ((w6 `unsafeShiftR` 32) .&. 67108863) + base)
          pokeByteOff o 68 (fromIntegral (((w6 `unsafeShiftR` 58) .|. (w7 `unsafeShiftL` 6)) .&. 67108863) + base)
          pokeByteOff o 72 (fromIntegral ((w7 `unsafeShiftR` 20) .&. 67108863) + base)
          pokeByteOff o 76 (fromIntegral (((w7 `unsafeShiftR` 46) .|. (w8 `unsafeShiftL` 18)) .&. 67108863) + base)
          pokeByteOff o 80 (fromIntegral ((w8 `unsafeShiftR` 8) .&. 67108863) + base)
          pokeByteOff o 84 (fromIntegral ((w8 `unsafeShiftR` 34) .&. 67108863) + base)
          pokeByteOff o 88 (fromIntegral (((w8 `unsafeShiftR` 60) .|. (w9 `unsafeShiftL` 4)) .&. 67108863) + base)
          pokeByteOff o 92 (fromIntegral ((w9 `unsafeShiftR` 22) .&. 67108863) + base)
          pokeByteOff o 96 (fromIntegral (((w9 `unsafeShiftR` 48) .|. (w10 `unsafeShiftL` 16)) .&. 67108863) + base)
          pokeByteOff o 100 (fromIntegral ((w10 `unsafeShiftR` 10) .&. 67108863) + base)
          pokeByteOff o 104 (fromIntegral ((w10 `unsafeShiftR` 36) .&. 67108863) + base)
          pokeByteOff o 108 (fromIntegral (((w10 `unsafeShiftR` 62) .|. (w11 `unsafeShiftL` 2)) .&. 67108863) + base)
          pokeByteOff o 112 (fromIntegral ((w11 `unsafeShiftR` 24) .&. 67108863) + base)
          pokeByteOff o 116 (fromIntegral (((w11 `unsafeShiftR` 50) .|. (w12 `unsafeShiftL` 14)) .&. 67108863) + base)
          pokeByteOff o 120 (fromIntegral ((w12 `unsafeShiftR` 12) .&. 67108863) + base)
          pokeByteOff o 124 (fromIntegral ((w12 `unsafeShiftR` 38) .&. 67108863) + base)
          pokeByteOff o 128 (fromIntegral (w13 .&. 67108863) + base)
          pokeByteOff o 132 (fromIntegral ((w13 `unsafeShiftR` 26) .&. 67108863) + base)
          pokeByteOff o 136 (fromIntegral (((w13 `unsafeShiftR` 52) .|. (w14 `unsafeShiftL` 12)) .&. 67108863) + base)
          pokeByteOff o 140 (fromIntegral ((w14 `unsafeShiftR` 14) .&. 67108863) + base)
          pokeByteOff o 144 (fromIntegral (((w14 `unsafeShiftR` 40) .|. (w15 `unsafeShiftL` 24)) .&. 67108863) + base)
          pokeByteOff o 148 (fromIntegral ((w15 `unsafeShiftR` 2) .&. 67108863) + base)
          pokeByteOff o 152 (fromIntegral ((w15 `unsafeShiftR` 28) .&. 67108863) + base)
          pokeByteOff o 156 (fromIntegral (((w15 `unsafeShiftR` 54) .|. (w16 `unsafeShiftL` 10)) .&. 67108863) + base)
          pokeByteOff o 160 (fromIntegral ((w16 `unsafeShiftR` 16) .&. 67108863) + base)
          pokeByteOff o 164 (fromIntegral (((w16 `unsafeShiftR` 42) .|. (w17 `unsafeShiftL` 22)) .&. 67108863) + base)
          pokeByteOff o 168 (fromIntegral ((w17 `unsafeShiftR` 4) .&. 67108863) + base)
          pokeByteOff o 172 (fromIntegral ((w17 `unsafeShiftR` 30) .&. 67108863) + base)
          pokeByteOff o 176 (fromIntegral (((w17 `unsafeShiftR` 56) .|. (w18 `unsafeShiftL` 8)) .&. 67108863) + base)
          pokeByteOff o 180 (fromIntegral ((w18 `unsafeShiftR` 18) .&. 67108863) + base)
          pokeByteOff o 184 (fromIntegral (((w18 `unsafeShiftR` 44) .|. (w19 `unsafeShiftL` 20)) .&. 67108863) + base)
          pokeByteOff o 188 (fromIntegral ((w19 `unsafeShiftR` 6) .&. 67108863) + base)
          pokeByteOff o 192 (fromIntegral ((w19 `unsafeShiftR` 32) .&. 67108863) + base)
          pokeByteOff o 196 (fromIntegral (((w19 `unsafeShiftR` 58) .|. (w20 `unsafeShiftL` 6)) .&. 67108863) + base)
          pokeByteOff o 200 (fromIntegral ((w20 `unsafeShiftR` 20) .&. 67108863) + base)
          pokeByteOff o 204 (fromIntegral (((w20 `unsafeShiftR` 46) .|. (w21 `unsafeShiftL` 18)) .&. 67108863) + base)
          pokeByteOff o 208 (fromIntegral ((w21 `unsafeShiftR` 8) .&. 67108863) + base)
          pokeByteOff o 212 (fromIntegral ((w21 `unsafeShiftR` 34) .&. 67108863) + base)
          pokeByteOff o 216 (fromIntegral (((w21 `unsafeShiftR` 60) .|. (w22 `unsafeShiftL` 4)) .&. 67108863) + base)
          pokeByteOff o 220 (fromIntegral ((w22 `unsafeShiftR` 22) .&. 67108863) + base)
          pokeByteOff o 224 (fromIntegral (((w22 `unsafeShiftR` 48) .|. (w23 `unsafeShiftL` 16)) .&. 67108863) + base)
          pokeByteOff o 228 (fromIntegral ((w23 `unsafeShiftR` 10) .&. 67108863) + base)
          pokeByteOff o 232 (fromIntegral ((w23 `unsafeShiftR` 36) .&. 67108863) + base)
          pokeByteOff o 236 (fromIntegral (((w23 `unsafeShiftR` 62) .|. (w24 `unsafeShiftL` 2)) .&. 67108863) + base)
          pokeByteOff o 240 (fromIntegral ((w24 `unsafeShiftR` 24) .&. 67108863) + base)
          pokeByteOff o 244 (fromIntegral (((w24 `unsafeShiftR` 50) .|. (w25 `unsafeShiftL` 14)) .&. 67108863) + base)
          pokeByteOff o 248 (fromIntegral ((w25 `unsafeShiftR` 12) .&. 67108863) + base)
          pokeByteOff o 252 (fromIntegral ((w25 `unsafeShiftR` 38) .&. 67108863) + base)
          go (i `plusPtr` 208) (o `plusPtr` 256) (g + 64)

unpack27 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack27 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          w5 <- peekByteOff i 40 :: IO Word64
          w6 <- peekByteOff i 48 :: IO Word64
          w7 <- peekByteOff i 56 :: IO Word64
          w8 <- peekByteOff i 64 :: IO Word64
          w9 <- peekByteOff i 72 :: IO Word64
          w10 <- peekByteOff i 80 :: IO Word64
          w11 <- peekByteOff i 88 :: IO Word64
          w12 <- peekByteOff i 96 :: IO Word64
          w13 <- peekByteOff i 104 :: IO Word64
          w14 <- peekByteOff i 112 :: IO Word64
          w15 <- peekByteOff i 120 :: IO Word64
          w16 <- peekByteOff i 128 :: IO Word64
          w17 <- peekByteOff i 136 :: IO Word64
          w18 <- peekByteOff i 144 :: IO Word64
          w19 <- peekByteOff i 152 :: IO Word64
          w20 <- peekByteOff i 160 :: IO Word64
          w21 <- peekByteOff i 168 :: IO Word64
          w22 <- peekByteOff i 176 :: IO Word64
          w23 <- peekByteOff i 184 :: IO Word64
          w24 <- peekByteOff i 192 :: IO Word64
          w25 <- peekByteOff i 200 :: IO Word64
          w26 <- peekByteOff i 208 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 134217727) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 27) .&. 134217727) + base)
          pokeByteOff o 8 (fromIntegral (((w0 `unsafeShiftR` 54) .|. (w1 `unsafeShiftL` 10)) .&. 134217727) + base)
          pokeByteOff o 12 (fromIntegral ((w1 `unsafeShiftR` 17) .&. 134217727) + base)
          pokeByteOff o 16 (fromIntegral (((w1 `unsafeShiftR` 44) .|. (w2 `unsafeShiftL` 20)) .&. 134217727) + base)
          pokeByteOff o 20 (fromIntegral ((w2 `unsafeShiftR` 7) .&. 134217727) + base)
          pokeByteOff o 24 (fromIntegral ((w2 `unsafeShiftR` 34) .&. 134217727) + base)
          pokeByteOff o 28 (fromIntegral (((w2 `unsafeShiftR` 61) .|. (w3 `unsafeShiftL` 3)) .&. 134217727) + base)
          pokeByteOff o 32 (fromIntegral ((w3 `unsafeShiftR` 24) .&. 134217727) + base)
          pokeByteOff o 36 (fromIntegral (((w3 `unsafeShiftR` 51) .|. (w4 `unsafeShiftL` 13)) .&. 134217727) + base)
          pokeByteOff o 40 (fromIntegral ((w4 `unsafeShiftR` 14) .&. 134217727) + base)
          pokeByteOff o 44 (fromIntegral (((w4 `unsafeShiftR` 41) .|. (w5 `unsafeShiftL` 23)) .&. 134217727) + base)
          pokeByteOff o 48 (fromIntegral ((w5 `unsafeShiftR` 4) .&. 134217727) + base)
          pokeByteOff o 52 (fromIntegral ((w5 `unsafeShiftR` 31) .&. 134217727) + base)
          pokeByteOff o 56 (fromIntegral (((w5 `unsafeShiftR` 58) .|. (w6 `unsafeShiftL` 6)) .&. 134217727) + base)
          pokeByteOff o 60 (fromIntegral ((w6 `unsafeShiftR` 21) .&. 134217727) + base)
          pokeByteOff o 64 (fromIntegral (((w6 `unsafeShiftR` 48) .|. (w7 `unsafeShiftL` 16)) .&. 134217727) + base)
          pokeByteOff o 68 (fromIntegral ((w7 `unsafeShiftR` 11) .&. 134217727) + base)
          pokeByteOff o 72 (fromIntegral (((w7 `unsafeShiftR` 38) .|. (w8 `unsafeShiftL` 26)) .&. 134217727) + base)
          pokeByteOff o 76 (fromIntegral ((w8 `unsafeShiftR` 1) .&. 134217727) + base)
          pokeByteOff o 80 (fromIntegral ((w8 `unsafeShiftR` 28) .&. 134217727) + base)
          pokeByteOff o 84 (fromIntegral (((w8 `unsafeShiftR` 55) .|. (w9 `unsafeShiftL` 9)) .&. 134217727) + base)
          pokeByteOff o 88 (fromIntegral ((w9 `unsafeShiftR` 18) .&. 134217727) + base)
          pokeByteOff o 92 (fromIntegral (((w9 `unsafeShiftR` 45) .|. (w10 `unsafeShiftL` 19)) .&. 134217727) + base)
          pokeByteOff o 96 (fromIntegral ((w10 `unsafeShiftR` 8) .&. 134217727) + base)
          pokeByteOff o 100 (fromIntegral ((w10 `unsafeShiftR` 35) .&. 134217727) + base)
          pokeByteOff o 104 (fromIntegral (((w10 `unsafeShiftR` 62) .|. (w11 `unsafeShiftL` 2)) .&. 134217727) + base)
          pokeByteOff o 108 (fromIntegral ((w11 `unsafeShiftR` 25) .&. 134217727) + base)
          pokeByteOff o 112 (fromIntegral (((w11 `unsafeShiftR` 52) .|. (w12 `unsafeShiftL` 12)) .&. 134217727) + base)
          pokeByteOff o 116 (fromIntegral ((w12 `unsafeShiftR` 15) .&. 134217727) + base)
          pokeByteOff o 120 (fromIntegral (((w12 `unsafeShiftR` 42) .|. (w13 `unsafeShiftL` 22)) .&. 134217727) + base)
          pokeByteOff o 124 (fromIntegral ((w13 `unsafeShiftR` 5) .&. 134217727) + base)
          pokeByteOff o 128 (fromIntegral ((w13 `unsafeShiftR` 32) .&. 134217727) + base)
          pokeByteOff o 132 (fromIntegral (((w13 `unsafeShiftR` 59) .|. (w14 `unsafeShiftL` 5)) .&. 134217727) + base)
          pokeByteOff o 136 (fromIntegral ((w14 `unsafeShiftR` 22) .&. 134217727) + base)
          pokeByteOff o 140 (fromIntegral (((w14 `unsafeShiftR` 49) .|. (w15 `unsafeShiftL` 15)) .&. 134217727) + base)
          pokeByteOff o 144 (fromIntegral ((w15 `unsafeShiftR` 12) .&. 134217727) + base)
          pokeByteOff o 148 (fromIntegral (((w15 `unsafeShiftR` 39) .|. (w16 `unsafeShiftL` 25)) .&. 134217727) + base)
          pokeByteOff o 152 (fromIntegral ((w16 `unsafeShiftR` 2) .&. 134217727) + base)
          pokeByteOff o 156 (fromIntegral ((w16 `unsafeShiftR` 29) .&. 134217727) + base)
          pokeByteOff o 160 (fromIntegral (((w16 `unsafeShiftR` 56) .|. (w17 `unsafeShiftL` 8)) .&. 134217727) + base)
          pokeByteOff o 164 (fromIntegral ((w17 `unsafeShiftR` 19) .&. 134217727) + base)
          pokeByteOff o 168 (fromIntegral (((w17 `unsafeShiftR` 46) .|. (w18 `unsafeShiftL` 18)) .&. 134217727) + base)
          pokeByteOff o 172 (fromIntegral ((w18 `unsafeShiftR` 9) .&. 134217727) + base)
          pokeByteOff o 176 (fromIntegral ((w18 `unsafeShiftR` 36) .&. 134217727) + base)
          pokeByteOff o 180 (fromIntegral (((w18 `unsafeShiftR` 63) .|. (w19 `unsafeShiftL` 1)) .&. 134217727) + base)
          pokeByteOff o 184 (fromIntegral ((w19 `unsafeShiftR` 26) .&. 134217727) + base)
          pokeByteOff o 188 (fromIntegral (((w19 `unsafeShiftR` 53) .|. (w20 `unsafeShiftL` 11)) .&. 134217727) + base)
          pokeByteOff o 192 (fromIntegral ((w20 `unsafeShiftR` 16) .&. 134217727) + base)
          pokeByteOff o 196 (fromIntegral (((w20 `unsafeShiftR` 43) .|. (w21 `unsafeShiftL` 21)) .&. 134217727) + base)
          pokeByteOff o 200 (fromIntegral ((w21 `unsafeShiftR` 6) .&. 134217727) + base)
          pokeByteOff o 204 (fromIntegral ((w21 `unsafeShiftR` 33) .&. 134217727) + base)
          pokeByteOff o 208 (fromIntegral (((w21 `unsafeShiftR` 60) .|. (w22 `unsafeShiftL` 4)) .&. 134217727) + base)
          pokeByteOff o 212 (fromIntegral ((w22 `unsafeShiftR` 23) .&. 134217727) + base)
          pokeByteOff o 216 (fromIntegral (((w22 `unsafeShiftR` 50) .|. (w23 `unsafeShiftL` 14)) .&. 134217727) + base)
          pokeByteOff o 220 (fromIntegral ((w23 `unsafeShiftR` 13) .&. 134217727) + base)
          pokeByteOff o 224 (fromIntegral (((w23 `unsafeShiftR` 40) .|. (w24 `unsafeShiftL` 24)) .&. 134217727) + base)
          pokeByteOff o 228 (fromIntegral ((w24 `unsafeShiftR` 3) .&. 134217727) + base)
          pokeByteOff o 232 (fromIntegral ((w24 `unsafeShiftR` 30) .&. 134217727) + base)
          pokeByteOff o 236 (fromIntegral (((w24 `unsafeShiftR` 57) .|. (w25 `unsafeShiftL` 7)) .&. 134217727) + base)
          pokeByteOff o 240 (fromIntegral ((w25 `unsafeShiftR` 20) .&. 134217727) + base)
          pokeByteOff o 244 (fromIntegral (((w25 `unsafeShiftR` 47) .|. (w26 `unsafeShiftL` 17)) .&. 134217727) + base)
          pokeByteOff o 248 (fromIntegral ((w26 `unsafeShiftR` 10) .&. 134217727) + base)
          pokeByteOff o 252 (fromIntegral ((w26 `unsafeShiftR` 37) .&. 134217727) + base)
          go (i `plusPtr` 216) (o `plusPtr` 256) (g + 64)

unpack28 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack28 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          w5 <- peekByteOff i 40 :: IO Word64
          w6 <- peekByteOff i 48 :: IO Word64
          w7 <- peekByteOff i 56 :: IO Word64
          w8 <- peekByteOff i 64 :: IO Word64
          w9 <- peekByteOff i 72 :: IO Word64
          w10 <- peekByteOff i 80 :: IO Word64
          w11 <- peekByteOff i 88 :: IO Word64
          w12 <- peekByteOff i 96 :: IO Word64
          w13 <- peekByteOff i 104 :: IO Word64
          w14 <- peekByteOff i 112 :: IO Word64
          w15 <- peekByteOff i 120 :: IO Word64
          w16 <- peekByteOff i 128 :: IO Word64
          w17 <- peekByteOff i 136 :: IO Word64
          w18 <- peekByteOff i 144 :: IO Word64
          w19 <- peekByteOff i 152 :: IO Word64
          w20 <- peekByteOff i 160 :: IO Word64
          w21 <- peekByteOff i 168 :: IO Word64
          w22 <- peekByteOff i 176 :: IO Word64
          w23 <- peekByteOff i 184 :: IO Word64
          w24 <- peekByteOff i 192 :: IO Word64
          w25 <- peekByteOff i 200 :: IO Word64
          w26 <- peekByteOff i 208 :: IO Word64
          w27 <- peekByteOff i 216 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 268435455) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 28) .&. 268435455) + base)
          pokeByteOff o 8 (fromIntegral (((w0 `unsafeShiftR` 56) .|. (w1 `unsafeShiftL` 8)) .&. 268435455) + base)
          pokeByteOff o 12 (fromIntegral ((w1 `unsafeShiftR` 20) .&. 268435455) + base)
          pokeByteOff o 16 (fromIntegral (((w1 `unsafeShiftR` 48) .|. (w2 `unsafeShiftL` 16)) .&. 268435455) + base)
          pokeByteOff o 20 (fromIntegral ((w2 `unsafeShiftR` 12) .&. 268435455) + base)
          pokeByteOff o 24 (fromIntegral (((w2 `unsafeShiftR` 40) .|. (w3 `unsafeShiftL` 24)) .&. 268435455) + base)
          pokeByteOff o 28 (fromIntegral ((w3 `unsafeShiftR` 4) .&. 268435455) + base)
          pokeByteOff o 32 (fromIntegral ((w3 `unsafeShiftR` 32) .&. 268435455) + base)
          pokeByteOff o 36 (fromIntegral (((w3 `unsafeShiftR` 60) .|. (w4 `unsafeShiftL` 4)) .&. 268435455) + base)
          pokeByteOff o 40 (fromIntegral ((w4 `unsafeShiftR` 24) .&. 268435455) + base)
          pokeByteOff o 44 (fromIntegral (((w4 `unsafeShiftR` 52) .|. (w5 `unsafeShiftL` 12)) .&. 268435455) + base)
          pokeByteOff o 48 (fromIntegral ((w5 `unsafeShiftR` 16) .&. 268435455) + base)
          pokeByteOff o 52 (fromIntegral (((w5 `unsafeShiftR` 44) .|. (w6 `unsafeShiftL` 20)) .&. 268435455) + base)
          pokeByteOff o 56 (fromIntegral ((w6 `unsafeShiftR` 8) .&. 268435455) + base)
          pokeByteOff o 60 (fromIntegral ((w6 `unsafeShiftR` 36) .&. 268435455) + base)
          pokeByteOff o 64 (fromIntegral (w7 .&. 268435455) + base)
          pokeByteOff o 68 (fromIntegral ((w7 `unsafeShiftR` 28) .&. 268435455) + base)
          pokeByteOff o 72 (fromIntegral (((w7 `unsafeShiftR` 56) .|. (w8 `unsafeShiftL` 8)) .&. 268435455) + base)
          pokeByteOff o 76 (fromIntegral ((w8 `unsafeShiftR` 20) .&. 268435455) + base)
          pokeByteOff o 80 (fromIntegral (((w8 `unsafeShiftR` 48) .|. (w9 `unsafeShiftL` 16)) .&. 268435455) + base)
          pokeByteOff o 84 (fromIntegral ((w9 `unsafeShiftR` 12) .&. 268435455) + base)
          pokeByteOff o 88 (fromIntegral (((w9 `unsafeShiftR` 40) .|. (w10 `unsafeShiftL` 24)) .&. 268435455) + base)
          pokeByteOff o 92 (fromIntegral ((w10 `unsafeShiftR` 4) .&. 268435455) + base)
          pokeByteOff o 96 (fromIntegral ((w10 `unsafeShiftR` 32) .&. 268435455) + base)
          pokeByteOff o 100 (fromIntegral (((w10 `unsafeShiftR` 60) .|. (w11 `unsafeShiftL` 4)) .&. 268435455) + base)
          pokeByteOff o 104 (fromIntegral ((w11 `unsafeShiftR` 24) .&. 268435455) + base)
          pokeByteOff o 108 (fromIntegral (((w11 `unsafeShiftR` 52) .|. (w12 `unsafeShiftL` 12)) .&. 268435455) + base)
          pokeByteOff o 112 (fromIntegral ((w12 `unsafeShiftR` 16) .&. 268435455) + base)
          pokeByteOff o 116 (fromIntegral (((w12 `unsafeShiftR` 44) .|. (w13 `unsafeShiftL` 20)) .&. 268435455) + base)
          pokeByteOff o 120 (fromIntegral ((w13 `unsafeShiftR` 8) .&. 268435455) + base)
          pokeByteOff o 124 (fromIntegral ((w13 `unsafeShiftR` 36) .&. 268435455) + base)
          pokeByteOff o 128 (fromIntegral (w14 .&. 268435455) + base)
          pokeByteOff o 132 (fromIntegral ((w14 `unsafeShiftR` 28) .&. 268435455) + base)
          pokeByteOff o 136 (fromIntegral (((w14 `unsafeShiftR` 56) .|. (w15 `unsafeShiftL` 8)) .&. 268435455) + base)
          pokeByteOff o 140 (fromIntegral ((w15 `unsafeShiftR` 20) .&. 268435455) + base)
          pokeByteOff o 144 (fromIntegral (((w15 `unsafeShiftR` 48) .|. (w16 `unsafeShiftL` 16)) .&. 268435455) + base)
          pokeByteOff o 148 (fromIntegral ((w16 `unsafeShiftR` 12) .&. 268435455) + base)
          pokeByteOff o 152 (fromIntegral (((w16 `unsafeShiftR` 40) .|. (w17 `unsafeShiftL` 24)) .&. 268435455) + base)
          pokeByteOff o 156 (fromIntegral ((w17 `unsafeShiftR` 4) .&. 268435455) + base)
          pokeByteOff o 160 (fromIntegral ((w17 `unsafeShiftR` 32) .&. 268435455) + base)
          pokeByteOff o 164 (fromIntegral (((w17 `unsafeShiftR` 60) .|. (w18 `unsafeShiftL` 4)) .&. 268435455) + base)
          pokeByteOff o 168 (fromIntegral ((w18 `unsafeShiftR` 24) .&. 268435455) + base)
          pokeByteOff o 172 (fromIntegral (((w18 `unsafeShiftR` 52) .|. (w19 `unsafeShiftL` 12)) .&. 268435455) + base)
          pokeByteOff o 176 (fromIntegral ((w19 `unsafeShiftR` 16) .&. 268435455) + base)
          pokeByteOff o 180 (fromIntegral (((w19 `unsafeShiftR` 44) .|. (w20 `unsafeShiftL` 20)) .&. 268435455) + base)
          pokeByteOff o 184 (fromIntegral ((w20 `unsafeShiftR` 8) .&. 268435455) + base)
          pokeByteOff o 188 (fromIntegral ((w20 `unsafeShiftR` 36) .&. 268435455) + base)
          pokeByteOff o 192 (fromIntegral (w21 .&. 268435455) + base)
          pokeByteOff o 196 (fromIntegral ((w21 `unsafeShiftR` 28) .&. 268435455) + base)
          pokeByteOff o 200 (fromIntegral (((w21 `unsafeShiftR` 56) .|. (w22 `unsafeShiftL` 8)) .&. 268435455) + base)
          pokeByteOff o 204 (fromIntegral ((w22 `unsafeShiftR` 20) .&. 268435455) + base)
          pokeByteOff o 208 (fromIntegral (((w22 `unsafeShiftR` 48) .|. (w23 `unsafeShiftL` 16)) .&. 268435455) + base)
          pokeByteOff o 212 (fromIntegral ((w23 `unsafeShiftR` 12) .&. 268435455) + base)
          pokeByteOff o 216 (fromIntegral (((w23 `unsafeShiftR` 40) .|. (w24 `unsafeShiftL` 24)) .&. 268435455) + base)
          pokeByteOff o 220 (fromIntegral ((w24 `unsafeShiftR` 4) .&. 268435455) + base)
          pokeByteOff o 224 (fromIntegral ((w24 `unsafeShiftR` 32) .&. 268435455) + base)
          pokeByteOff o 228 (fromIntegral (((w24 `unsafeShiftR` 60) .|. (w25 `unsafeShiftL` 4)) .&. 268435455) + base)
          pokeByteOff o 232 (fromIntegral ((w25 `unsafeShiftR` 24) .&. 268435455) + base)
          pokeByteOff o 236 (fromIntegral (((w25 `unsafeShiftR` 52) .|. (w26 `unsafeShiftL` 12)) .&. 268435455) + base)
          pokeByteOff o 240 (fromIntegral ((w26 `unsafeShiftR` 16) .&. 268435455) + base)
          pokeByteOff o 244 (fromIntegral (((w26 `unsafeShiftR` 44) .|. (w27 `unsafeShiftL` 20)) .&. 268435455) + base)
          pokeByteOff o 248 (fromIntegral ((w27 `unsafeShiftR` 8) .&. 268435455) + base)
          pokeByteOff o 252 (fromIntegral ((w27 `unsafeShiftR` 36) .&. 268435455) + base)
          go (i `plusPtr` 224) (o `plusPtr` 256) (g + 64)

unpack29 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack29 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          w5 <- peekByteOff i 40 :: IO Word64
          w6 <- peekByteOff i 48 :: IO Word64
          w7 <- peekByteOff i 56 :: IO Word64
          w8 <- peekByteOff i 64 :: IO Word64
          w9 <- peekByteOff i 72 :: IO Word64
          w10 <- peekByteOff i 80 :: IO Word64
          w11 <- peekByteOff i 88 :: IO Word64
          w12 <- peekByteOff i 96 :: IO Word64
          w13 <- peekByteOff i 104 :: IO Word64
          w14 <- peekByteOff i 112 :: IO Word64
          w15 <- peekByteOff i 120 :: IO Word64
          w16 <- peekByteOff i 128 :: IO Word64
          w17 <- peekByteOff i 136 :: IO Word64
          w18 <- peekByteOff i 144 :: IO Word64
          w19 <- peekByteOff i 152 :: IO Word64
          w20 <- peekByteOff i 160 :: IO Word64
          w21 <- peekByteOff i 168 :: IO Word64
          w22 <- peekByteOff i 176 :: IO Word64
          w23 <- peekByteOff i 184 :: IO Word64
          w24 <- peekByteOff i 192 :: IO Word64
          w25 <- peekByteOff i 200 :: IO Word64
          w26 <- peekByteOff i 208 :: IO Word64
          w27 <- peekByteOff i 216 :: IO Word64
          w28 <- peekByteOff i 224 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 536870911) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 29) .&. 536870911) + base)
          pokeByteOff o 8 (fromIntegral (((w0 `unsafeShiftR` 58) .|. (w1 `unsafeShiftL` 6)) .&. 536870911) + base)
          pokeByteOff o 12 (fromIntegral ((w1 `unsafeShiftR` 23) .&. 536870911) + base)
          pokeByteOff o 16 (fromIntegral (((w1 `unsafeShiftR` 52) .|. (w2 `unsafeShiftL` 12)) .&. 536870911) + base)
          pokeByteOff o 20 (fromIntegral ((w2 `unsafeShiftR` 17) .&. 536870911) + base)
          pokeByteOff o 24 (fromIntegral (((w2 `unsafeShiftR` 46) .|. (w3 `unsafeShiftL` 18)) .&. 536870911) + base)
          pokeByteOff o 28 (fromIntegral ((w3 `unsafeShiftR` 11) .&. 536870911) + base)
          pokeByteOff o 32 (fromIntegral (((w3 `unsafeShiftR` 40) .|. (w4 `unsafeShiftL` 24)) .&. 536870911) + base)
          pokeByteOff o 36 (fromIntegral ((w4 `unsafeShiftR` 5) .&. 536870911) + base)
          pokeByteOff o 40 (fromIntegral ((w4 `unsafeShiftR` 34) .&. 536870911) + base)
          pokeByteOff o 44 (fromIntegral (((w4 `unsafeShiftR` 63) .|. (w5 `unsafeShiftL` 1)) .&. 536870911) + base)
          pokeByteOff o 48 (fromIntegral ((w5 `unsafeShiftR` 28) .&. 536870911) + base)
          pokeByteOff o 52 (fromIntegral (((w5 `unsafeShiftR` 57) .|. (w6 `unsafeShiftL` 7)) .&. 536870911) + base)
          pokeByteOff o 56 (fromIntegral ((w6 `unsafeShiftR` 22) .&. 536870911) + base)
          pokeByteOff o 60 (fromIntegral (((w6 `unsafeShiftR` 51) .|. (w7 `unsafeShiftL` 13)) .&. 536870911) + base)
          pokeByteOff o 64 (fromIntegral ((w7 `unsafeShiftR` 16) .&. 536870911) + base)
          pokeByteOff o 68 (fromIntegral (((w7 `unsafeShiftR` 45) .|. (w8 `unsafeShiftL` 19)) .&. 536870911) + base)
          pokeByteOff o 72 (fromIntegral ((w8 `unsafeShiftR` 10) .&. 536870911) + base)
          pokeByteOff o 76 (fromIntegral (((w8 `unsafeShiftR` 39) .|. (w9 `unsafeShiftL` 25)) .&. 536870911) + base)
          pokeByteOff o 80 (fromIntegral ((w9 `unsafeShiftR` 4) .&. 536870911) + base)
          pokeByteOff o 84 (fromIntegral ((w9 `unsafeShiftR` 33) .&. 536870911) + base)
          pokeByteOff o 88 (fromIntegral (((w9 `unsafeShiftR` 62) .|. (w10 `unsafeShiftL` 2)) .&. 536870911) + base)
          pokeByteOff o 92 (fromIntegral ((w10 `unsafeShiftR` 27) .&. 536870911) + base)
          pokeByteOff o 96 (fromIntegral (((w10 `unsafeShiftR` 56) .|. (w11 `unsafeShiftL` 8)) .&. 536870911) + base)
          pokeByteOff o 100 (fromIntegral ((w11 `unsafeShiftR` 21) .&. 536870911) + base)
          pokeByteOff o 104 (fromIntegral (((w11 `unsafeShiftR` 50) .|. (w12 `unsafeShiftL` 14)) .&. 536870911) + base)
          pokeByteOff o 108 (fromIntegral ((w12 `unsafeShiftR` 15) .&. 536870911) + base)
          pokeByteOff o 112 (fromIntegral (((w12 `unsafeShiftR` 44) .|. (w13 `unsafeShiftL` 20)) .&. 536870911) + base)
          pokeByteOff o 116 (fromIntegral ((w13 `unsafeShiftR` 9) .&. 536870911) + base)
          pokeByteOff o 120 (fromIntegral (((w13 `unsafeShiftR` 38) .|. (w14 `unsafeShiftL` 26)) .&. 536870911) + base)
          pokeByteOff o 124 (fromIntegral ((w14 `unsafeShiftR` 3) .&. 536870911) + base)
          pokeByteOff o 128 (fromIntegral ((w14 `unsafeShiftR` 32) .&. 536870911) + base)
          pokeByteOff o 132 (fromIntegral (((w14 `unsafeShiftR` 61) .|. (w15 `unsafeShiftL` 3)) .&. 536870911) + base)
          pokeByteOff o 136 (fromIntegral ((w15 `unsafeShiftR` 26) .&. 536870911) + base)
          pokeByteOff o 140 (fromIntegral (((w15 `unsafeShiftR` 55) .|. (w16 `unsafeShiftL` 9)) .&. 536870911) + base)
          pokeByteOff o 144 (fromIntegral ((w16 `unsafeShiftR` 20) .&. 536870911) + base)
          pokeByteOff o 148 (fromIntegral (((w16 `unsafeShiftR` 49) .|. (w17 `unsafeShiftL` 15)) .&. 536870911) + base)
          pokeByteOff o 152 (fromIntegral ((w17 `unsafeShiftR` 14) .&. 536870911) + base)
          pokeByteOff o 156 (fromIntegral (((w17 `unsafeShiftR` 43) .|. (w18 `unsafeShiftL` 21)) .&. 536870911) + base)
          pokeByteOff o 160 (fromIntegral ((w18 `unsafeShiftR` 8) .&. 536870911) + base)
          pokeByteOff o 164 (fromIntegral (((w18 `unsafeShiftR` 37) .|. (w19 `unsafeShiftL` 27)) .&. 536870911) + base)
          pokeByteOff o 168 (fromIntegral ((w19 `unsafeShiftR` 2) .&. 536870911) + base)
          pokeByteOff o 172 (fromIntegral ((w19 `unsafeShiftR` 31) .&. 536870911) + base)
          pokeByteOff o 176 (fromIntegral (((w19 `unsafeShiftR` 60) .|. (w20 `unsafeShiftL` 4)) .&. 536870911) + base)
          pokeByteOff o 180 (fromIntegral ((w20 `unsafeShiftR` 25) .&. 536870911) + base)
          pokeByteOff o 184 (fromIntegral (((w20 `unsafeShiftR` 54) .|. (w21 `unsafeShiftL` 10)) .&. 536870911) + base)
          pokeByteOff o 188 (fromIntegral ((w21 `unsafeShiftR` 19) .&. 536870911) + base)
          pokeByteOff o 192 (fromIntegral (((w21 `unsafeShiftR` 48) .|. (w22 `unsafeShiftL` 16)) .&. 536870911) + base)
          pokeByteOff o 196 (fromIntegral ((w22 `unsafeShiftR` 13) .&. 536870911) + base)
          pokeByteOff o 200 (fromIntegral (((w22 `unsafeShiftR` 42) .|. (w23 `unsafeShiftL` 22)) .&. 536870911) + base)
          pokeByteOff o 204 (fromIntegral ((w23 `unsafeShiftR` 7) .&. 536870911) + base)
          pokeByteOff o 208 (fromIntegral (((w23 `unsafeShiftR` 36) .|. (w24 `unsafeShiftL` 28)) .&. 536870911) + base)
          pokeByteOff o 212 (fromIntegral ((w24 `unsafeShiftR` 1) .&. 536870911) + base)
          pokeByteOff o 216 (fromIntegral ((w24 `unsafeShiftR` 30) .&. 536870911) + base)
          pokeByteOff o 220 (fromIntegral (((w24 `unsafeShiftR` 59) .|. (w25 `unsafeShiftL` 5)) .&. 536870911) + base)
          pokeByteOff o 224 (fromIntegral ((w25 `unsafeShiftR` 24) .&. 536870911) + base)
          pokeByteOff o 228 (fromIntegral (((w25 `unsafeShiftR` 53) .|. (w26 `unsafeShiftL` 11)) .&. 536870911) + base)
          pokeByteOff o 232 (fromIntegral ((w26 `unsafeShiftR` 18) .&. 536870911) + base)
          pokeByteOff o 236 (fromIntegral (((w26 `unsafeShiftR` 47) .|. (w27 `unsafeShiftL` 17)) .&. 536870911) + base)
          pokeByteOff o 240 (fromIntegral ((w27 `unsafeShiftR` 12) .&. 536870911) + base)
          pokeByteOff o 244 (fromIntegral (((w27 `unsafeShiftR` 41) .|. (w28 `unsafeShiftL` 23)) .&. 536870911) + base)
          pokeByteOff o 248 (fromIntegral ((w28 `unsafeShiftR` 6) .&. 536870911) + base)
          pokeByteOff o 252 (fromIntegral ((w28 `unsafeShiftR` 35) .&. 536870911) + base)
          go (i `plusPtr` 232) (o `plusPtr` 256) (g + 64)

unpack30 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack30 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          w5 <- peekByteOff i 40 :: IO Word64
          w6 <- peekByteOff i 48 :: IO Word64
          w7 <- peekByteOff i 56 :: IO Word64
          w8 <- peekByteOff i 64 :: IO Word64
          w9 <- peekByteOff i 72 :: IO Word64
          w10 <- peekByteOff i 80 :: IO Word64
          w11 <- peekByteOff i 88 :: IO Word64
          w12 <- peekByteOff i 96 :: IO Word64
          w13 <- peekByteOff i 104 :: IO Word64
          w14 <- peekByteOff i 112 :: IO Word64
          w15 <- peekByteOff i 120 :: IO Word64
          w16 <- peekByteOff i 128 :: IO Word64
          w17 <- peekByteOff i 136 :: IO Word64
          w18 <- peekByteOff i 144 :: IO Word64
          w19 <- peekByteOff i 152 :: IO Word64
          w20 <- peekByteOff i 160 :: IO Word64
          w21 <- peekByteOff i 168 :: IO Word64
          w22 <- peekByteOff i 176 :: IO Word64
          w23 <- peekByteOff i 184 :: IO Word64
          w24 <- peekByteOff i 192 :: IO Word64
          w25 <- peekByteOff i 200 :: IO Word64
          w26 <- peekByteOff i 208 :: IO Word64
          w27 <- peekByteOff i 216 :: IO Word64
          w28 <- peekByteOff i 224 :: IO Word64
          w29 <- peekByteOff i 232 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 1073741823) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 30) .&. 1073741823) + base)
          pokeByteOff o 8 (fromIntegral (((w0 `unsafeShiftR` 60) .|. (w1 `unsafeShiftL` 4)) .&. 1073741823) + base)
          pokeByteOff o 12 (fromIntegral ((w1 `unsafeShiftR` 26) .&. 1073741823) + base)
          pokeByteOff o 16 (fromIntegral (((w1 `unsafeShiftR` 56) .|. (w2 `unsafeShiftL` 8)) .&. 1073741823) + base)
          pokeByteOff o 20 (fromIntegral ((w2 `unsafeShiftR` 22) .&. 1073741823) + base)
          pokeByteOff o 24 (fromIntegral (((w2 `unsafeShiftR` 52) .|. (w3 `unsafeShiftL` 12)) .&. 1073741823) + base)
          pokeByteOff o 28 (fromIntegral ((w3 `unsafeShiftR` 18) .&. 1073741823) + base)
          pokeByteOff o 32 (fromIntegral (((w3 `unsafeShiftR` 48) .|. (w4 `unsafeShiftL` 16)) .&. 1073741823) + base)
          pokeByteOff o 36 (fromIntegral ((w4 `unsafeShiftR` 14) .&. 1073741823) + base)
          pokeByteOff o 40 (fromIntegral (((w4 `unsafeShiftR` 44) .|. (w5 `unsafeShiftL` 20)) .&. 1073741823) + base)
          pokeByteOff o 44 (fromIntegral ((w5 `unsafeShiftR` 10) .&. 1073741823) + base)
          pokeByteOff o 48 (fromIntegral (((w5 `unsafeShiftR` 40) .|. (w6 `unsafeShiftL` 24)) .&. 1073741823) + base)
          pokeByteOff o 52 (fromIntegral ((w6 `unsafeShiftR` 6) .&. 1073741823) + base)
          pokeByteOff o 56 (fromIntegral (((w6 `unsafeShiftR` 36) .|. (w7 `unsafeShiftL` 28)) .&. 1073741823) + base)
          pokeByteOff o 60 (fromIntegral ((w7 `unsafeShiftR` 2) .&. 1073741823) + base)
          pokeByteOff o 64 (fromIntegral ((w7 `unsafeShiftR` 32) .&. 1073741823) + base)
          pokeByteOff o 68 (fromIntegral (((w7 `unsafeShiftR` 62) .|. (w8 `unsafeShiftL` 2)) .&. 1073741823) + base)
          pokeByteOff o 72 (fromIntegral ((w8 `unsafeShiftR` 28) .&. 1073741823) + base)
          pokeByteOff o 76 (fromIntegral (((w8 `unsafeShiftR` 58) .|. (w9 `unsafeShiftL` 6)) .&. 1073741823) + base)
          pokeByteOff o 80 (fromIntegral ((w9 `unsafeShiftR` 24) .&. 1073741823) + base)
          pokeByteOff o 84 (fromIntegral (((w9 `unsafeShiftR` 54) .|. (w10 `unsafeShiftL` 10)) .&. 1073741823) + base)
          pokeByteOff o 88 (fromIntegral ((w10 `unsafeShiftR` 20) .&. 1073741823) + base)
          pokeByteOff o 92 (fromIntegral (((w10 `unsafeShiftR` 50) .|. (w11 `unsafeShiftL` 14)) .&. 1073741823) + base)
          pokeByteOff o 96 (fromIntegral ((w11 `unsafeShiftR` 16) .&. 1073741823) + base)
          pokeByteOff o 100 (fromIntegral (((w11 `unsafeShiftR` 46) .|. (w12 `unsafeShiftL` 18)) .&. 1073741823) + base)
          pokeByteOff o 104 (fromIntegral ((w12 `unsafeShiftR` 12) .&. 1073741823) + base)
          pokeByteOff o 108 (fromIntegral (((w12 `unsafeShiftR` 42) .|. (w13 `unsafeShiftL` 22)) .&. 1073741823) + base)
          pokeByteOff o 112 (fromIntegral ((w13 `unsafeShiftR` 8) .&. 1073741823) + base)
          pokeByteOff o 116 (fromIntegral (((w13 `unsafeShiftR` 38) .|. (w14 `unsafeShiftL` 26)) .&. 1073741823) + base)
          pokeByteOff o 120 (fromIntegral ((w14 `unsafeShiftR` 4) .&. 1073741823) + base)
          pokeByteOff o 124 (fromIntegral ((w14 `unsafeShiftR` 34) .&. 1073741823) + base)
          pokeByteOff o 128 (fromIntegral (w15 .&. 1073741823) + base)
          pokeByteOff o 132 (fromIntegral ((w15 `unsafeShiftR` 30) .&. 1073741823) + base)
          pokeByteOff o 136 (fromIntegral (((w15 `unsafeShiftR` 60) .|. (w16 `unsafeShiftL` 4)) .&. 1073741823) + base)
          pokeByteOff o 140 (fromIntegral ((w16 `unsafeShiftR` 26) .&. 1073741823) + base)
          pokeByteOff o 144 (fromIntegral (((w16 `unsafeShiftR` 56) .|. (w17 `unsafeShiftL` 8)) .&. 1073741823) + base)
          pokeByteOff o 148 (fromIntegral ((w17 `unsafeShiftR` 22) .&. 1073741823) + base)
          pokeByteOff o 152 (fromIntegral (((w17 `unsafeShiftR` 52) .|. (w18 `unsafeShiftL` 12)) .&. 1073741823) + base)
          pokeByteOff o 156 (fromIntegral ((w18 `unsafeShiftR` 18) .&. 1073741823) + base)
          pokeByteOff o 160 (fromIntegral (((w18 `unsafeShiftR` 48) .|. (w19 `unsafeShiftL` 16)) .&. 1073741823) + base)
          pokeByteOff o 164 (fromIntegral ((w19 `unsafeShiftR` 14) .&. 1073741823) + base)
          pokeByteOff o 168 (fromIntegral (((w19 `unsafeShiftR` 44) .|. (w20 `unsafeShiftL` 20)) .&. 1073741823) + base)
          pokeByteOff o 172 (fromIntegral ((w20 `unsafeShiftR` 10) .&. 1073741823) + base)
          pokeByteOff o 176 (fromIntegral (((w20 `unsafeShiftR` 40) .|. (w21 `unsafeShiftL` 24)) .&. 1073741823) + base)
          pokeByteOff o 180 (fromIntegral ((w21 `unsafeShiftR` 6) .&. 1073741823) + base)
          pokeByteOff o 184 (fromIntegral (((w21 `unsafeShiftR` 36) .|. (w22 `unsafeShiftL` 28)) .&. 1073741823) + base)
          pokeByteOff o 188 (fromIntegral ((w22 `unsafeShiftR` 2) .&. 1073741823) + base)
          pokeByteOff o 192 (fromIntegral ((w22 `unsafeShiftR` 32) .&. 1073741823) + base)
          pokeByteOff o 196 (fromIntegral (((w22 `unsafeShiftR` 62) .|. (w23 `unsafeShiftL` 2)) .&. 1073741823) + base)
          pokeByteOff o 200 (fromIntegral ((w23 `unsafeShiftR` 28) .&. 1073741823) + base)
          pokeByteOff o 204 (fromIntegral (((w23 `unsafeShiftR` 58) .|. (w24 `unsafeShiftL` 6)) .&. 1073741823) + base)
          pokeByteOff o 208 (fromIntegral ((w24 `unsafeShiftR` 24) .&. 1073741823) + base)
          pokeByteOff o 212 (fromIntegral (((w24 `unsafeShiftR` 54) .|. (w25 `unsafeShiftL` 10)) .&. 1073741823) + base)
          pokeByteOff o 216 (fromIntegral ((w25 `unsafeShiftR` 20) .&. 1073741823) + base)
          pokeByteOff o 220 (fromIntegral (((w25 `unsafeShiftR` 50) .|. (w26 `unsafeShiftL` 14)) .&. 1073741823) + base)
          pokeByteOff o 224 (fromIntegral ((w26 `unsafeShiftR` 16) .&. 1073741823) + base)
          pokeByteOff o 228 (fromIntegral (((w26 `unsafeShiftR` 46) .|. (w27 `unsafeShiftL` 18)) .&. 1073741823) + base)
          pokeByteOff o 232 (fromIntegral ((w27 `unsafeShiftR` 12) .&. 1073741823) + base)
          pokeByteOff o 236 (fromIntegral (((w27 `unsafeShiftR` 42) .|. (w28 `unsafeShiftL` 22)) .&. 1073741823) + base)
          pokeByteOff o 240 (fromIntegral ((w28 `unsafeShiftR` 8) .&. 1073741823) + base)
          pokeByteOff o 244 (fromIntegral (((w28 `unsafeShiftR` 38) .|. (w29 `unsafeShiftL` 26)) .&. 1073741823) + base)
          pokeByteOff o 248 (fromIntegral ((w29 `unsafeShiftR` 4) .&. 1073741823) + base)
          pokeByteOff o 252 (fromIntegral ((w29 `unsafeShiftR` 34) .&. 1073741823) + base)
          go (i `plusPtr` 240) (o `plusPtr` 256) (g + 64)

unpack31 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack31 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          w0 <- peekByteOff i 0 :: IO Word64
          w1 <- peekByteOff i 8 :: IO Word64
          w2 <- peekByteOff i 16 :: IO Word64
          w3 <- peekByteOff i 24 :: IO Word64
          w4 <- peekByteOff i 32 :: IO Word64
          w5 <- peekByteOff i 40 :: IO Word64
          w6 <- peekByteOff i 48 :: IO Word64
          w7 <- peekByteOff i 56 :: IO Word64
          w8 <- peekByteOff i 64 :: IO Word64
          w9 <- peekByteOff i 72 :: IO Word64
          w10 <- peekByteOff i 80 :: IO Word64
          w11 <- peekByteOff i 88 :: IO Word64
          w12 <- peekByteOff i 96 :: IO Word64
          w13 <- peekByteOff i 104 :: IO Word64
          w14 <- peekByteOff i 112 :: IO Word64
          w15 <- peekByteOff i 120 :: IO Word64
          w16 <- peekByteOff i 128 :: IO Word64
          w17 <- peekByteOff i 136 :: IO Word64
          w18 <- peekByteOff i 144 :: IO Word64
          w19 <- peekByteOff i 152 :: IO Word64
          w20 <- peekByteOff i 160 :: IO Word64
          w21 <- peekByteOff i 168 :: IO Word64
          w22 <- peekByteOff i 176 :: IO Word64
          w23 <- peekByteOff i 184 :: IO Word64
          w24 <- peekByteOff i 192 :: IO Word64
          w25 <- peekByteOff i 200 :: IO Word64
          w26 <- peekByteOff i 208 :: IO Word64
          w27 <- peekByteOff i 216 :: IO Word64
          w28 <- peekByteOff i 224 :: IO Word64
          w29 <- peekByteOff i 232 :: IO Word64
          w30 <- peekByteOff i 240 :: IO Word64
          pokeByteOff o 0 (fromIntegral (w0 .&. 2147483647) + base)
          pokeByteOff o 4 (fromIntegral ((w0 `unsafeShiftR` 31) .&. 2147483647) + base)
          pokeByteOff o 8 (fromIntegral (((w0 `unsafeShiftR` 62) .|. (w1 `unsafeShiftL` 2)) .&. 2147483647) + base)
          pokeByteOff o 12 (fromIntegral ((w1 `unsafeShiftR` 29) .&. 2147483647) + base)
          pokeByteOff o 16 (fromIntegral (((w1 `unsafeShiftR` 60) .|. (w2 `unsafeShiftL` 4)) .&. 2147483647) + base)
          pokeByteOff o 20 (fromIntegral ((w2 `unsafeShiftR` 27) .&. 2147483647) + base)
          pokeByteOff o 24 (fromIntegral (((w2 `unsafeShiftR` 58) .|. (w3 `unsafeShiftL` 6)) .&. 2147483647) + base)
          pokeByteOff o 28 (fromIntegral ((w3 `unsafeShiftR` 25) .&. 2147483647) + base)
          pokeByteOff o 32 (fromIntegral (((w3 `unsafeShiftR` 56) .|. (w4 `unsafeShiftL` 8)) .&. 2147483647) + base)
          pokeByteOff o 36 (fromIntegral ((w4 `unsafeShiftR` 23) .&. 2147483647) + base)
          pokeByteOff o 40 (fromIntegral (((w4 `unsafeShiftR` 54) .|. (w5 `unsafeShiftL` 10)) .&. 2147483647) + base)
          pokeByteOff o 44 (fromIntegral ((w5 `unsafeShiftR` 21) .&. 2147483647) + base)
          pokeByteOff o 48 (fromIntegral (((w5 `unsafeShiftR` 52) .|. (w6 `unsafeShiftL` 12)) .&. 2147483647) + base)
          pokeByteOff o 52 (fromIntegral ((w6 `unsafeShiftR` 19) .&. 2147483647) + base)
          pokeByteOff o 56 (fromIntegral (((w6 `unsafeShiftR` 50) .|. (w7 `unsafeShiftL` 14)) .&. 2147483647) + base)
          pokeByteOff o 60 (fromIntegral ((w7 `unsafeShiftR` 17) .&. 2147483647) + base)
          pokeByteOff o 64 (fromIntegral (((w7 `unsafeShiftR` 48) .|. (w8 `unsafeShiftL` 16)) .&. 2147483647) + base)
          pokeByteOff o 68 (fromIntegral ((w8 `unsafeShiftR` 15) .&. 2147483647) + base)
          pokeByteOff o 72 (fromIntegral (((w8 `unsafeShiftR` 46) .|. (w9 `unsafeShiftL` 18)) .&. 2147483647) + base)
          pokeByteOff o 76 (fromIntegral ((w9 `unsafeShiftR` 13) .&. 2147483647) + base)
          pokeByteOff o 80 (fromIntegral (((w9 `unsafeShiftR` 44) .|. (w10 `unsafeShiftL` 20)) .&. 2147483647) + base)
          pokeByteOff o 84 (fromIntegral ((w10 `unsafeShiftR` 11) .&. 2147483647) + base)
          pokeByteOff o 88 (fromIntegral (((w10 `unsafeShiftR` 42) .|. (w11 `unsafeShiftL` 22)) .&. 2147483647) + base)
          pokeByteOff o 92 (fromIntegral ((w11 `unsafeShiftR` 9) .&. 2147483647) + base)
          pokeByteOff o 96 (fromIntegral (((w11 `unsafeShiftR` 40) .|. (w12 `unsafeShiftL` 24)) .&. 2147483647) + base)
          pokeByteOff o 100 (fromIntegral ((w12 `unsafeShiftR` 7) .&. 2147483647) + base)
          pokeByteOff o 104 (fromIntegral (((w12 `unsafeShiftR` 38) .|. (w13 `unsafeShiftL` 26)) .&. 2147483647) + base)
          pokeByteOff o 108 (fromIntegral ((w13 `unsafeShiftR` 5) .&. 2147483647) + base)
          pokeByteOff o 112 (fromIntegral (((w13 `unsafeShiftR` 36) .|. (w14 `unsafeShiftL` 28)) .&. 2147483647) + base)
          pokeByteOff o 116 (fromIntegral ((w14 `unsafeShiftR` 3) .&. 2147483647) + base)
          pokeByteOff o 120 (fromIntegral (((w14 `unsafeShiftR` 34) .|. (w15 `unsafeShiftL` 30)) .&. 2147483647) + base)
          pokeByteOff o 124 (fromIntegral ((w15 `unsafeShiftR` 1) .&. 2147483647) + base)
          pokeByteOff o 128 (fromIntegral ((w15 `unsafeShiftR` 32) .&. 2147483647) + base)
          pokeByteOff o 132 (fromIntegral (((w15 `unsafeShiftR` 63) .|. (w16 `unsafeShiftL` 1)) .&. 2147483647) + base)
          pokeByteOff o 136 (fromIntegral ((w16 `unsafeShiftR` 30) .&. 2147483647) + base)
          pokeByteOff o 140 (fromIntegral (((w16 `unsafeShiftR` 61) .|. (w17 `unsafeShiftL` 3)) .&. 2147483647) + base)
          pokeByteOff o 144 (fromIntegral ((w17 `unsafeShiftR` 28) .&. 2147483647) + base)
          pokeByteOff o 148 (fromIntegral (((w17 `unsafeShiftR` 59) .|. (w18 `unsafeShiftL` 5)) .&. 2147483647) + base)
          pokeByteOff o 152 (fromIntegral ((w18 `unsafeShiftR` 26) .&. 2147483647) + base)
          pokeByteOff o 156 (fromIntegral (((w18 `unsafeShiftR` 57) .|. (w19 `unsafeShiftL` 7)) .&. 2147483647) + base)
          pokeByteOff o 160 (fromIntegral ((w19 `unsafeShiftR` 24) .&. 2147483647) + base)
          pokeByteOff o 164 (fromIntegral (((w19 `unsafeShiftR` 55) .|. (w20 `unsafeShiftL` 9)) .&. 2147483647) + base)
          pokeByteOff o 168 (fromIntegral ((w20 `unsafeShiftR` 22) .&. 2147483647) + base)
          pokeByteOff o 172 (fromIntegral (((w20 `unsafeShiftR` 53) .|. (w21 `unsafeShiftL` 11)) .&. 2147483647) + base)
          pokeByteOff o 176 (fromIntegral ((w21 `unsafeShiftR` 20) .&. 2147483647) + base)
          pokeByteOff o 180 (fromIntegral (((w21 `unsafeShiftR` 51) .|. (w22 `unsafeShiftL` 13)) .&. 2147483647) + base)
          pokeByteOff o 184 (fromIntegral ((w22 `unsafeShiftR` 18) .&. 2147483647) + base)
          pokeByteOff o 188 (fromIntegral (((w22 `unsafeShiftR` 49) .|. (w23 `unsafeShiftL` 15)) .&. 2147483647) + base)
          pokeByteOff o 192 (fromIntegral ((w23 `unsafeShiftR` 16) .&. 2147483647) + base)
          pokeByteOff o 196 (fromIntegral (((w23 `unsafeShiftR` 47) .|. (w24 `unsafeShiftL` 17)) .&. 2147483647) + base)
          pokeByteOff o 200 (fromIntegral ((w24 `unsafeShiftR` 14) .&. 2147483647) + base)
          pokeByteOff o 204 (fromIntegral (((w24 `unsafeShiftR` 45) .|. (w25 `unsafeShiftL` 19)) .&. 2147483647) + base)
          pokeByteOff o 208 (fromIntegral ((w25 `unsafeShiftR` 12) .&. 2147483647) + base)
          pokeByteOff o 212 (fromIntegral (((w25 `unsafeShiftR` 43) .|. (w26 `unsafeShiftL` 21)) .&. 2147483647) + base)
          pokeByteOff o 216 (fromIntegral ((w26 `unsafeShiftR` 10) .&. 2147483647) + base)
          pokeByteOff o 220 (fromIntegral (((w26 `unsafeShiftR` 41) .|. (w27 `unsafeShiftL` 23)) .&. 2147483647) + base)
          pokeByteOff o 224 (fromIntegral ((w27 `unsafeShiftR` 8) .&. 2147483647) + base)
          pokeByteOff o 228 (fromIntegral (((w27 `unsafeShiftR` 39) .|. (w28 `unsafeShiftL` 25)) .&. 2147483647) + base)
          pokeByteOff o 232 (fromIntegral ((w28 `unsafeShiftR` 6) .&. 2147483647) + base)
          pokeByteOff o 236 (fromIntegral (((w28 `unsafeShiftR` 37) .|. (w29 `unsafeShiftL` 27)) .&. 2147483647) + base)
          pokeByteOff o 240 (fromIntegral ((w29 `unsafeShiftR` 4) .&. 2147483647) + base)
          pokeByteOff o 244 (fromIntegral (((w29 `unsafeShiftR` 35) .|. (w30 `unsafeShiftL` 29)) .&. 2147483647) + base)
          pokeByteOff o 248 (fromIntegral ((w30 `unsafeShiftR` 2) .&. 2147483647) + base)
          pokeByteOff o 252 (fromIntegral ((w30 `unsafeShiftR` 33) .&. 2147483647) + base)
          go (i `plusPtr` 248) (o `plusPtr` 256) (g + 64)

unpack32 :: Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpack32 !inp !out !n !base = go inp out 0
  where
    go :: Ptr Word64 -> Ptr Int32 -> Int -> IO ()
    go !i !o !g
      | g >= n = return ()
      | otherwise = do
          v0 <- peekByteOff i 0 :: IO Int32
          pokeByteOff o 0 (v0 + base)
          v1 <- peekByteOff i 4 :: IO Int32
          pokeByteOff o 4 (v1 + base)
          v2 <- peekByteOff i 8 :: IO Int32
          pokeByteOff o 8 (v2 + base)
          v3 <- peekByteOff i 12 :: IO Int32
          pokeByteOff o 12 (v3 + base)
          v4 <- peekByteOff i 16 :: IO Int32
          pokeByteOff o 16 (v4 + base)
          v5 <- peekByteOff i 20 :: IO Int32
          pokeByteOff o 20 (v5 + base)
          v6 <- peekByteOff i 24 :: IO Int32
          pokeByteOff o 24 (v6 + base)
          v7 <- peekByteOff i 28 :: IO Int32
          pokeByteOff o 28 (v7 + base)
          v8 <- peekByteOff i 32 :: IO Int32
          pokeByteOff o 32 (v8 + base)
          v9 <- peekByteOff i 36 :: IO Int32
          pokeByteOff o 36 (v9 + base)
          v10 <- peekByteOff i 40 :: IO Int32
          pokeByteOff o 40 (v10 + base)
          v11 <- peekByteOff i 44 :: IO Int32
          pokeByteOff o 44 (v11 + base)
          v12 <- peekByteOff i 48 :: IO Int32
          pokeByteOff o 48 (v12 + base)
          v13 <- peekByteOff i 52 :: IO Int32
          pokeByteOff o 52 (v13 + base)
          v14 <- peekByteOff i 56 :: IO Int32
          pokeByteOff o 56 (v14 + base)
          v15 <- peekByteOff i 60 :: IO Int32
          pokeByteOff o 60 (v15 + base)
          v16 <- peekByteOff i 64 :: IO Int32
          pokeByteOff o 64 (v16 + base)
          v17 <- peekByteOff i 68 :: IO Int32
          pokeByteOff o 68 (v17 + base)
          v18 <- peekByteOff i 72 :: IO Int32
          pokeByteOff o 72 (v18 + base)
          v19 <- peekByteOff i 76 :: IO Int32
          pokeByteOff o 76 (v19 + base)
          v20 <- peekByteOff i 80 :: IO Int32
          pokeByteOff o 80 (v20 + base)
          v21 <- peekByteOff i 84 :: IO Int32
          pokeByteOff o 84 (v21 + base)
          v22 <- peekByteOff i 88 :: IO Int32
          pokeByteOff o 88 (v22 + base)
          v23 <- peekByteOff i 92 :: IO Int32
          pokeByteOff o 92 (v23 + base)
          v24 <- peekByteOff i 96 :: IO Int32
          pokeByteOff o 96 (v24 + base)
          v25 <- peekByteOff i 100 :: IO Int32
          pokeByteOff o 100 (v25 + base)
          v26 <- peekByteOff i 104 :: IO Int32
          pokeByteOff o 104 (v26 + base)
          v27 <- peekByteOff i 108 :: IO Int32
          pokeByteOff o 108 (v27 + base)
          v28 <- peekByteOff i 112 :: IO Int32
          pokeByteOff o 112 (v28 + base)
          v29 <- peekByteOff i 116 :: IO Int32
          pokeByteOff o 116 (v29 + base)
          v30 <- peekByteOff i 120 :: IO Int32
          pokeByteOff o 120 (v30 + base)
          v31 <- peekByteOff i 124 :: IO Int32
          pokeByteOff o 124 (v31 + base)
          v32 <- peekByteOff i 128 :: IO Int32
          pokeByteOff o 128 (v32 + base)
          v33 <- peekByteOff i 132 :: IO Int32
          pokeByteOff o 132 (v33 + base)
          v34 <- peekByteOff i 136 :: IO Int32
          pokeByteOff o 136 (v34 + base)
          v35 <- peekByteOff i 140 :: IO Int32
          pokeByteOff o 140 (v35 + base)
          v36 <- peekByteOff i 144 :: IO Int32
          pokeByteOff o 144 (v36 + base)
          v37 <- peekByteOff i 148 :: IO Int32
          pokeByteOff o 148 (v37 + base)
          v38 <- peekByteOff i 152 :: IO Int32
          pokeByteOff o 152 (v38 + base)
          v39 <- peekByteOff i 156 :: IO Int32
          pokeByteOff o 156 (v39 + base)
          v40 <- peekByteOff i 160 :: IO Int32
          pokeByteOff o 160 (v40 + base)
          v41 <- peekByteOff i 164 :: IO Int32
          pokeByteOff o 164 (v41 + base)
          v42 <- peekByteOff i 168 :: IO Int32
          pokeByteOff o 168 (v42 + base)
          v43 <- peekByteOff i 172 :: IO Int32
          pokeByteOff o 172 (v43 + base)
          v44 <- peekByteOff i 176 :: IO Int32
          pokeByteOff o 176 (v44 + base)
          v45 <- peekByteOff i 180 :: IO Int32
          pokeByteOff o 180 (v45 + base)
          v46 <- peekByteOff i 184 :: IO Int32
          pokeByteOff o 184 (v46 + base)
          v47 <- peekByteOff i 188 :: IO Int32
          pokeByteOff o 188 (v47 + base)
          v48 <- peekByteOff i 192 :: IO Int32
          pokeByteOff o 192 (v48 + base)
          v49 <- peekByteOff i 196 :: IO Int32
          pokeByteOff o 196 (v49 + base)
          v50 <- peekByteOff i 200 :: IO Int32
          pokeByteOff o 200 (v50 + base)
          v51 <- peekByteOff i 204 :: IO Int32
          pokeByteOff o 204 (v51 + base)
          v52 <- peekByteOff i 208 :: IO Int32
          pokeByteOff o 208 (v52 + base)
          v53 <- peekByteOff i 212 :: IO Int32
          pokeByteOff o 212 (v53 + base)
          v54 <- peekByteOff i 216 :: IO Int32
          pokeByteOff o 216 (v54 + base)
          v55 <- peekByteOff i 220 :: IO Int32
          pokeByteOff o 220 (v55 + base)
          v56 <- peekByteOff i 224 :: IO Int32
          pokeByteOff o 224 (v56 + base)
          v57 <- peekByteOff i 228 :: IO Int32
          pokeByteOff o 228 (v57 + base)
          v58 <- peekByteOff i 232 :: IO Int32
          pokeByteOff o 232 (v58 + base)
          v59 <- peekByteOff i 236 :: IO Int32
          pokeByteOff o 236 (v59 + base)
          v60 <- peekByteOff i 240 :: IO Int32
          pokeByteOff o 240 (v60 + base)
          v61 <- peekByteOff i 244 :: IO Int32
          pokeByteOff o 244 (v61 + base)
          v62 <- peekByteOff i 248 :: IO Int32
          pokeByteOff o 248 (v62 + base)
          v63 <- peekByteOff i 252 :: IO Int32
          pokeByteOff o 252 (v63 + base)
          go (i `plusPtr` 256) (o `plusPtr` 256) (g + 64)

unpackWidth :: Int -> Ptr Word64 -> Ptr Int32 -> Int -> Int32 -> IO ()
unpackWidth w = case w of
  1 -> unpack1
  2 -> unpack2
  3 -> unpack3
  4 -> unpack4
  5 -> unpack5
  6 -> unpack6
  7 -> unpack7
  8 -> unpack8
  9 -> unpack9
  10 -> unpack10
  11 -> unpack11
  12 -> unpack12
  13 -> unpack13
  14 -> unpack14
  15 -> unpack15
  16 -> unpack16
  17 -> unpack17
  18 -> unpack18
  19 -> unpack19
  20 -> unpack20
  21 -> unpack21
  22 -> unpack22
  23 -> unpack23
  24 -> unpack24
  25 -> unpack25
  26 -> unpack26
  27 -> unpack27
  28 -> unpack28
  29 -> unpack29
  30 -> unpack30
  31 -> unpack31
  32 -> unpack32
  _ -> \_ _ _ _ -> return ()
