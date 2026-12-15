{-# LANGUAGE BangPatterns, MagicHash, UnboxedTuples #-}
-- v7 (docs/V7.md ; olap/SPEC.md) : banc OLAP en Haskell, porté de la référence C (olap/c/olap.c), même architecture,
-- aux deux niveaux. Ce que le niveau spécialisé ajoute est dans le module Level : Portable.hs (rien : aucune
-- vectorisation explicite, aucune construction propre à une famille de processeurs) ou Special.hs, selon ce que
-- build.sh compile sous ce nom. Paquets livrés avec GHC seulement (base, bytestring).
--
-- Usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]
--   requêtes : t1 t6 t9 t18 ts (données de TPC-H) c4 c12 c16 c20 c33 c36 (ClickBench) vk (SIFT1M)
--   sortie   : une ligne « RESULT;requête;niveau;fils;répétition;secondes;empreinte » par répétition ; l'empreinte est
--              le FNV-1a 64 bits du résultat canonique, que --print écrit aussi.
--
-- Rien des données ne vit sur le tas du ramasse-miettes : colonnes, arènes, tables, tampons et vecteurs de travail
-- sont de la mémoire du système, lue et écrite par adresse (Ptr, Storable). Les structures de la référence (table,
-- liste, tampons de partition) gardent leur forme : des mots à des positions fixes. Les boucles sont des fonctions
-- récursives terminales à arguments stricts, que le compilateur garde en registres.
module Main (main) where

import Control.Concurrent
import Control.Monad
import Data.Bits
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as BC
import Data.IORef
import Data.Int
import GHC.Int (Int32 (I32#))
import Data.List (intercalate, sortBy)
import Data.Word
import Foreign.C.Types
import Foreign.Marshal.Alloc (alloca)
import Foreign.Ptr
import Foreign.Storable
import GHC.Clock (getMonotonicTimeNSec)
import GHC.Exts
import GHC.IO (IO (..))
import Level
import System.Environment (getArgs)
import System.Exit
import System.IO
import Text.Printf (printf)
import UnpackGen (unpackWidth)

pBits, vec, chunk, block, nPart, maxT, arenaBlock, hugePage, step, vkDim, vkK, vkTile :: Int
pBits = 10                 -- bits de partition
vec = 2048                 -- lignes d'un vecteur
chunk = 16384              -- octets utiles d'un morceau de tampon de partition
block = 65536              -- lignes d'un bloc : un morceau
step = 2048                -- lignes entre deux jalons du format ; vec en est un multiple
vkDim = 128                -- VK : composantes d'un vecteur
vkK = 10                   -- VK : voisins gardés
vkTile = 64                -- VK : vecteurs d'une tranche
nPart = 1 `shiftL` pBits   -- partitions des grandes tables
maxT = 64                  -- fils au plus
arenaBlock = 32 `shiftL` 20  -- octets d'un bloc d'arène
hugePage = 1 `shiftL` 21   -- octets d'une page large

k1, k2 :: Word64
k1 = 0x9E3779B97F4A7C15
k2 = 0xC2B2AE3D27D4EB4F

dieWith :: String -> IO a
dieWith msg = hSetEncoding stderr utf8 >> hPutStrLn stderr ("olap : " ++ msg) >> exitWith (ExitFailure 2)

-- ------------------------------------------------------------------------------------------------ mémoire
type P = Ptr Word8

ri :: P -> Int -> IO Int  -- un mot de 64 bits
ri = peekByteOff
{-# INLINE ri #-}
wi :: P -> Int -> Int -> IO ()
wi = pokeByteOff
{-# INLINE wi #-}
r64 :: P -> Int -> IO Word64
r64 = peekByteOff
{-# INLINE r64 #-}
w64 :: P -> Int -> Word64 -> IO ()
w64 = pokeByteOff
{-# INLINE w64 #-}
r32 :: P -> Int -> IO Int  -- un mot de 32 bits, signé
r32 p o = fromIntegral <$> (peekByteOff p o :: IO Int32)
{-# INLINE r32 #-}
w32 :: P -> Int -> Int -> IO ()
w32 p o v = pokeByteOff p o (fromIntegral v :: Int32)
{-# INLINE w32 #-}
r8 :: P -> Int -> IO Word8
r8 = peekByteOff
{-# INLINE r8 #-}
rp :: P -> Int -> IO P  -- une adresse
rp = peekByteOff
{-# INLINE rp #-}
wp :: P -> Int -> P -> IO ()
wp = pokeByteOff
{-# INLINE wp #-}

foreign import ccall unsafe "posix_memalign" c_posix_memalign :: Ptr P -> CSize -> CSize -> IO CInt
foreign import ccall unsafe "madvise" c_madvise :: P -> CSize -> CInt -> IO CInt
foreign import ccall unsafe "memcmp" c_memcmp :: P -> P -> CSize -> IO CInt
foreign import ccall unsafe "memset" c_memset :: P -> CInt -> CSize -> IO P
foreign import ccall unsafe "memcpy" c_memcpy :: P -> P -> CSize -> IO P

alignedAlloc :: Int -> Int -> IO P
alignedAlloc align n = alloca $ \pp -> do
  r <- c_posix_memalign pp (fromIntegral align) (fromIntegral n)
  when (r /= 0) (dieWith "mémoire")
  peek pp

-- Petites structures, alignées sur une ligne de cache et mises à zéro.
structs :: Int -> IO P
structs n = do
  p <- alignedAlloc 64 n
  _ <- c_memset p 0 (fromIntegral n)
  return p

-- Toute la mémoire des données (colonnes chargées, arènes, vecteurs de travail) vient du système par zones alignées
-- sur 2 Mio et signalées comme pages larges : les accès dispersés (tampons de partition, tables, octets des chaînes)
-- y coûtent moins de défauts de TLB.
hugeAlloc :: Int -> IO P
hugeAlloc bytes = do
  let n = (bytes + hugePage - 1) .&. complement (hugePage - 1)
  p <- alignedAlloc hugePage n
  _ <- c_madvise p (fromIntegral n) 14  -- MADV_HUGEPAGE
  return p

-- Une arène par fil (16 octets : premier bloc, bloc en cours) : allocation par déplacement d'un pointeur, remise à
-- zéro du pointeur à chaque exécution ; la mémoire est gardée d'une répétition à l'autre. Un bloc commence par
-- 64 octets : suivant, capacité, octets pris.
arenaAlloc :: P -> Int -> IO P
arenaAlloc a bytes = go
  where
    n = (bytes + 63) .&. complement 63
    go = do
      b <- rp a 8
      if b == nullPtr
        then grow b
        else do
          used <- ri b 16
          cap <- ri b 8
          if used + n <= cap
            then wi b 16 (used + n) >> return (b `plusPtr` (64 + used))
            else do
              next <- rp b 0
              fits <- if next == nullPtr then return False else (>= n) <$> ri next 8
              if fits then wp a 8 next >> wi next 16 0 >> go else grow b
    grow b = do
      let cap = max n (arenaBlock - 64)
      nb <- hugeAlloc (64 + cap)
      wi nb 8 cap
      wi nb 16 0
      if b == nullPtr
        then wp nb 0 nullPtr >> wp a 0 nb
        else rp b 0 >>= wp nb 0 >> wp b 0 nb
      wp a 8 nb
      go

arenaReset :: P -> IO ()
arenaReset a = do
  first <- rp a 0
  wp a 8 first
  when (first /= nullPtr) (wi first 16 0)

-- ------------------------------------------------------------------------------------------------ fils persistants
-- Un fil léger par cœur, épinglé (forkOn) ; chacun attend sa tâche dans une boîte (MVar). Le fil 0 est celui qui
-- lance les phases.
data Pool = Pool [MVar (Int -> IO ())] (MVar ())

poolStart :: Int -> IO Pool
poolStart n = do
  done <- newEmptyMVar
  boxes <- forM [1 .. n - 1] $ \i -> do
    box <- newEmptyMVar
    _ <- forkOn i (forever (takeMVar box >>= \f -> f i >> putMVar done ()))
    return box
  return (Pool boxes done)

-- Compteur de morceaux partagé : deux mots, le prochain morceau (pris par une addition atomique) et leur nombre.
data Counter = Counter (MutableByteArray# RealWorld)

newCounter :: IO Counter
newCounter = IO $ \s -> case newByteArray# 128# s of (# s1, a #) -> (# s1, Counter a #)

counterSet :: Counter -> Int -> IO ()
counterSet (Counter a) (I# n) = IO $ \s -> case writeIntArray# a 0# 0# s of s1 -> (# writeIntArray# a 8# n s1, () #)

takeNext :: Counter -> IO Int
takeNext (Counter a) = IO $ \s -> case fetchAddIntArray# a 0# 1# s of
  (# s1, i #) -> case readIntArray# a 8# s1 of
    (# s2, n #) -> (# s2, if isTrue# (i <# n) then I# i else -1 #)
{-# INLINE takeNext #-}

-- ------------------------------------------------------------------------------------------------ état commun
-- Vecteurs de travail d'un fil, à des positions fixes d'une zone à lui : onze vecteurs de 32 bits, trois de 64 bits,
-- deux de la taille d'un bloc.
scratchSize :: Int
scratchSize = hugePage

data Env = Env
  { eNt :: !Int
  , eData :: String
  , eArenas :: !P       -- 64 octets par fil
  , eScratch :: !P
  , eParts :: !P
  , eParts2 :: !P
  , eCounter :: !Counter
  , eYears :: !(Ptr Int32)  -- premier jour de chaque année à partir de 1970
  , ePool :: !Pool
  , eRes :: !(IORef [B.ByteString])
  }

arenaOf :: Env -> Int -> P
arenaOf env tid = eArenas env `plusPtr` (64 * tid)
{-# INLINE arenaOf #-}

data S = S
  { sA, sB, sC, sD, sE, sF, sG, sSel, sSel2, sPos, sTmp :: !(Ptr Int32)
  , sX, sY :: !(Ptr Int64)
  , sH :: !(Ptr Word64)
  , sLen, sRows :: !(Ptr Int32)
  }

scratchOf :: Env -> Int -> S
scratchOf env tid =
  S { sA = v 0, sB = v 1, sC = v 2, sD = v 3, sE = v 4, sF = v 5, sG = v 6, sSel = v 7, sSel2 = v 8, sTmp = v 9, sPos = v 10
    , sX = at (11 * 4 * vec), sY = at (11 * 4 * vec + 8 * vec), sH = at (11 * 4 * vec + 16 * vec)
    , sLen = at (11 * 4 * vec + 24 * vec), sRows = at (11 * 4 * vec + 24 * vec + 4 * block) }
  where
    base = eScratch env `plusPtr` (scratchSize * tid) :: P
    at :: Int -> Ptr a
    at o = castPtr (base `plusPtr` o)
    v :: Int -> Ptr Int32
    v i = at (4 * vec * i)
{-# INLINE scratchOf #-}

-- Exécute f sur tous les fils et attend la fin de tous.
run :: Env -> (Int -> IO ()) -> IO ()
run env f = do
  let Pool boxes done = ePool env
  mapM_ (`putMVar` f) boxes
  f 0
  mapM_ (\_ -> takeMVar done) boxes

-- Morceaux pris au compteur partagé, un à un.
forMorsels :: Env -> (Int -> IO ()) -> IO ()
forMorsels env body = go
  where
    go = do
      b <- takeNext (eCounter env)
      when (b >= 0) (body b >> go)
{-# INLINE forMorsels #-}

-- Vecteurs d'un bloc de count lignes : (première ligne, nombre de lignes).
forVectors :: Int -> (Int -> Int -> IO ()) -> IO ()
forVectors count body = go 0
  where
    go !st
      | st >= count = return ()
      | otherwise = body st (min (count - st) vec) >> go (st + vec)
{-# INLINE forVectors #-}

forN :: Int -> (Int -> IO ()) -> IO ()
forN n body = go 0
  where
    go !i
      | i >= n = return ()
      | otherwise = body i >> go (i + 1)
{-# INLINE forN #-}

addTo :: P -> Int -> IO ()  -- cumul dans un mot de la mémoire du fil
addTo p v = ri p 0 >>= \x -> wi p 0 (x + v)
{-# INLINE addTo #-}

addAt :: P -> Int -> Int -> IO ()  -- cumul dans le mot à o octets de p
addAt p o v = ri p o >>= \x -> wi p o (x + v)
{-# INLINE addAt #-}

-- ------------------------------------------------------------------------------------------------ colonnes
-- Une entrée du répertoire des blocs occupe 48 octets : minimum, maximum, position des données, position dans la
-- zone annexe, puis largeur, compte, encodage et paramètre de l'encodage (32 bits chacun).
data Col = Col { cKind :: !Int, cNrows :: !Int, cNblocks :: !Int, cAuxCount :: !Int, cDir :: !P, cData :: !P, cAux :: !P }

colOpen :: Env -> String -> String -> IO Col
colOpen env table name = do
  h <- openBinaryFile (eData env ++ "/" ++ table ++ "/" ++ name ++ ".msc") ReadMode
  size <- fromIntegral <$> hFileSize h
  base <- hugeAlloc size  -- la colonne est lue en entier : données chaudes, en pages larges
  got <- hGetBuf h base size
  hClose h
  when (got /= size) (dieWith "lecture")
  magic <- r32 base 0
  when (magic /= 0x3243534D) (dieWith "format")  -- « MSC2 »
  kind <- r32 base 4
  blk <- r32 base 12
  when (blk /= block) (dieWith "taille de bloc")
  let h64 i = ri base (16 + 8 * i)
  nrows <- h64 0
  nblocks <- h64 1
  dir <- h64 2
  dat <- h64 3
  aux <- h64 4
  auxCount <- h64 5
  return Col { cKind = kind, cNrows = nrows, cNblocks = nblocks, cAuxCount = auxCount, cDir = base `plusPtr` dir
             , cData = base `plusPtr` dat, cAux = base `plusPtr` aux }

eMin, eMax, eDataOff, eAuxOff, eWidth, eCount, eEnc, ePar :: Col -> Int -> IO Int
eMin c b = ri (cDir c) (48 * b)
eMax c b = ri (cDir c) (48 * b + 8)
eDataOff c b = ri (cDir c) (48 * b + 16)
eAuxOff c b = ri (cDir c) (48 * b + 24)
eWidth c b = r32 (cDir c) (48 * b + 32)
eCount c b = r32 (cDir c) (48 * b + 36)
eEnc c b = r32 (cDir c) (48 * b + 40)
ePar c b = r32 (cDir c) (48 * b + 44)
{-# INLINE eEnc #-}
{-# INLINE ePar #-}
{-# INLINE eMin #-}
{-# INLINE eMax #-}
{-# INLINE eDataOff #-}
{-# INLINE eAuxOff #-}
{-# INLINE eWidth #-}
{-# INLINE eCount #-}

-- Octets des chaînes (genre 2) : la zone annexe ; ceux d'une colonne en dictionnaire suivent sa table de positions.
dictEntry :: Col -> Int -> IO (P, Int)
dictEntry c code = do
  p0 <- r32 (cAux c) (4 * code)
  p1 <- r32 (cAux c) (4 * code + 4)
  return (cAux c `plusPtr` (4 * (cAuxCount c + 1) + p0), p1 - p0)

-- ------------------------------------------------------------------------------------------------ décodage
fill :: Ptr Int32 -> Int -> Int32 -> IO ()
fill out n v = forN n (\i -> pokeElemOff out i v)

-- Les routines par largeur sont dans UnpackGen.hs. Décode n valeurs de w bits, compactées à partir de l'adresse inp,
-- et leur ajoute base ; écrit des groupes entiers de 64.
unpackBits :: P -> Int -> Int -> Int -> Ptr Int32 -> IO ()
unpackBits inp w n base out
  | w == 0 = fill out n (fromIntegral base)
  | otherwise = unpackWidth w (castPtr inp) out n (fromIntegral base)

-- Les mêmes valeurs aux positions pos (rangs à partir de l'adresse inp), dans l'ordre : out[i] est celle de pos[i].
selBits :: P -> Int -> Int -> Ptr Int32 -> Int -> Ptr Int32 -> IO ()
selBits inp w base0 pos n out
  | w == 0 = fill out n base
  | otherwise = go 0
  where
    base = fromIntegral base0 :: Int32
    mask = (1 `unsafeShiftL` w) - 1 :: Word64
    go !i
      | i >= n = return ()
      | otherwise = do
          p <- peekElemOff pos i
          let bit = fromIntegral p * w :: Int
              a = 8 * (bit `unsafeShiftR` 6)
              sh = bit .&. 63
          lo <- r64 inp a
          hi <- r64 inp (a + 8)
          let v = (lo `unsafeShiftR` sh) .|. ((hi `unsafeShiftL` 1) `unsafeShiftL` (63 - sh))
          pokeElemOff out i (fromIntegral (v .&. mask) + base)
          go (i + 1)
{-# INLINE selBits #-}

-- Dictionnaire : chaque code devient sa valeur.
dictMap :: P -> Ptr Int32 -> Int -> IO ()
dictMap dict out n = forN n $ \i -> do
  code <- peekElemOff out i
  (peekByteOff dict (4 * fromIntegral code) :: IO Int32) >>= pokeElemOff out i

-- Plages : les lignes [start, start + n) du bloc, remplies plage par plage à partir de celle du jalon. Le bloc
-- porte ses jalons, puis ses par valeurs, puis leurs fins.
fillRuns :: P -> Int -> Int -> Int -> Ptr Int32 -> IO ()
fillRuns marks par start n out = r32 marks (4 * (start `quot` step)) >>= \r0 -> go r0 start
  where
    vals = marks `plusPtr` (4 * (block `quot` step)) :: P
    ends = vals `plusPtr` (4 * par) :: P
    stop = start + n
    go !r !row
      | row >= stop = return ()
      | otherwise = do
          e <- min stop <$> r32 ends (4 * r)
          v <- peekByteOff vals (4 * r) :: IO Int32
          fill (out `plusPtr` (4 * (row - start))) (e - row) v
          go (r + 1) e

-- Deltas : out porte les écarts d'un vecteur de n lignes ; il reçoit ses valeurs, la première étant celle du jalon.
prefixSum :: Ptr Int32 -> Int -> Int32 -> IO ()
prefixSum out n first = pokeElemOff out 0 first >> go 1 first
  where
    go !i !v
      | i >= n = return ()
      | otherwise = do
          d <- peekElemOff out i
          pokeElemOff out i (v + d)
          go (i + 1) (v + d)

-- Décode n valeurs du bloc b à partir de la ligne start (multiple de 64 ; de step si le bloc est en plages ou en
-- deltas). Hors plages, écrit des groupes entiers de 64.
unpack :: Col -> Int -> Int -> Int -> Ptr Int32 -> IO ()
unpack c b start n out = do
  w <- eWidth c b
  enc <- eEnc c b
  off <- eDataOff c b
  let inp = cData c `plusPtr` off :: P
      groups s = 8 * ((s `unsafeShiftR` 6) * w)
  case enc of
    0 -> eMin c b >>= \base -> unpackBits (inp `plusPtr` groups start) w n base out
    1 -> do  -- dictionnaire : les valeurs, complétées à un mot, puis les codes
      par <- ePar c b
      unpackBits (inp `plusPtr` (8 * ((par + 1) `quot` 2) + groups start)) w n 0 out
      dictMap inp out n
    2 -> ePar c b >>= \par -> fillRuns inp par start n out  -- plages : jalons, valeurs, fins
    _ -> do  -- deltas : premières valeurs des vecteurs, plus petit écart, puis les écarts
      dmin <- r32 inp (4 * (block `quot` step))
      let deltas = inp `plusPtr` (8 * ((block `quot` step + 2) `quot` 2)) :: P
          go !o
            | o >= n = return ()
            | otherwise = do  -- vecteur par vecteur : chacun repart de son jalon
                let m = min (n - o) step
                    dst = out `plusPtr` (4 * o)
                unpackBits (deltas `plusPtr` groups (start + o)) w m dmin dst
                (peekByteOff inp (4 * ((start + o) `quot` step)) :: IO Int32) >>= prefixSum dst m
                go (o + step)
      go 0

-- Décode les valeurs du bloc b aux positions pos (lignes dans le bloc), dans l'ordre : out[i] est celle de pos[i].
-- Sur un bloc en plages ou en deltas, le vecteur qui porte la position est décodé en entier dans tmp.
unpackSel :: Col -> Int -> Ptr Int32 -> Int -> Ptr Int32 -> Ptr Int32 -> IO ()
unpackSel c b pos n out tmp = do
  w <- eWidth c b
  enc <- eEnc c b
  off <- eDataOff c b
  let inp = cData c `plusPtr` off :: P
  case enc of
    0 -> eMin c b >>= \base -> selBits inp w base pos n out
    1 -> do
      par <- ePar c b
      selBits (inp `plusPtr` (8 * ((par + 1) `quot` 2))) w 0 pos n out
      dictMap inp out n
    _ -> do
      count <- eCount c b
      let go !i !cur
            | i >= n = return ()
            | otherwise = do
                p <- fromIntegral <$> peekElemOff pos i :: IO Int
                let v = p `quot` step
                when (v /= cur) (unpack c b (v * step) (min (count - v * step) step) tmp)
                peekElemOff tmp (p - v * step) >>= pokeElemOff out i
                go (i + 1) v
      go 0 (-1)

-- ------------------------------------------------------------------------------------------------ hachage
hash64 :: Word64 -> Word64
hash64 k = let m = k * k1 in m `xor` (m `unsafeShiftR` 32)
{-# INLINE hash64 #-}

hashInt :: Int -> Word64
hashInt = hash64 . fromIntegral
{-# INLINE hashInt #-}

-- Octets : deux voies de mots de 64 bits ; le dernier mot, incomplet, est masqué (8 octets lisibles après la fin).
-- Le hachage est écrit dans out[j] : rendu comme valeur par la boucle, il serait rangé sur le tas à chaque appel.
hashBytesTo :: P -> Int -> Ptr Word64 -> Int -> IO ()
hashBytesTo p0 len out j = pairs p0 len (k1 `xor` fromIntegral len) k2
  where
    pairs !p !n !h1 !h2
      | n >= 16 = do
          a <- r64 p 0
          b <- r64 p 8
          pairs (p `plusPtr` 16) (n - 16) ((rotateL h1 5 `xor` a) * k1) ((rotateL h2 5 `xor` b) * k2)
      | n >= 8 = do
          a <- r64 p 0
          rest (p `plusPtr` 8) (n - 8) ((rotateL h1 5 `xor` a) * k1) h2
      | otherwise = rest p n h1 h2
    rest !p !n !h1 !h2
      | n /= 0 = do
          a <- r64 p 0
          finish h1 ((rotateL h2 5 `xor` (a .&. ((1 `unsafeShiftL` (8 * n)) - 1))) * k2)
      | otherwise = finish h1 h2
    finish !h1 !h2 =
      let h = (h1 `xor` rotateL h2 32) * k1
          g = h `xor` (h `unsafeShiftR` 32)
       in pokeElemOff out j (if g == 0 then 1 else g)  -- 0 marque une case vide
{-# INLINE hashBytesTo #-}

partOf :: Word64 -> Int
partOf h = fromIntegral (h `unsafeShiftR` (64 - pBits))
{-# INLINE partOf #-}

slot :: Word64 -> Int -> Int
slot h mask = fromIntegral h .&. mask
{-# INLINE slot #-}

-- ------------------------------------------------------------------------------------------------ table de hachage
-- Adressage ouvert, sondage linéaire, capacité en puissance de deux, clé et valeur dans la même case de 16 octets ;
-- doublement quand la table est à moitié pleine. Clés entières positives ou nulles ; -1 marque une case vide.
-- La table est une structure de 32 octets : cases, masque, compte, arène. Une case est désignée par son adresse ;
-- la valeur est à 8 octets de la clé.
mapInit :: P -> P -> Int -> IO ()
mapInit m a cap = do
  cells <- arenaAlloc a (cap * 16)
  _ <- c_memset cells 0xFF (fromIntegral (cap * 16))
  wp m 0 cells
  wi m 8 (cap - 1)
  wi m 16 0
  wp m 24 a

pow2For :: Int -> Int  -- capacité pour n clés : au moins le double, 16 au moins
pow2For n = go 16
  where
    go cap = if cap < 2 * n then go (2 * cap) else cap

-- Capacité de départ d'une table d'agrégation qui recevra n tuples : celle d'un huitième de n clés ; elle double
-- ensuite à la demande.
pow2Start :: Int -> Int
pow2Start n = pow2For (n `div` 8)

-- Rend l'adresse de la case de la clé, ou l'adresse nulle ; h est le hachage de la clé.
mapFindH :: P -> Int -> Word64 -> IO P
mapFindH m key h = do
  cells <- rp m 0
  mask <- ri m 8
  let go !i = do
        let c = cells `plusPtr` (16 * i)
        k <- ri c 0
        if k == key then return c else if k == -1 then return nullPtr else go ((i + 1) .&. mask)
  go (slot h mask)
{-# INLINE mapFindH #-}

mapFind :: P -> Int -> IO P
mapFind m key = mapFindH m key (hashInt key)
{-# INLINE mapFind #-}

mapGrow :: P -> IO ()
mapGrow m = do
  old <- rp m 0
  oldMask <- ri m 8
  count <- ri m 16
  a <- rp m 24
  mapInit m a (2 * (oldMask + 1))
  cells <- rp m 0
  mask <- ri m 8
  forN (oldMask + 1) $ \j -> do
    k <- ri old (16 * j)
    when (k /= -1) $ do
      let probe !i = do
            x <- ri cells (16 * i)
            if x /= -1 then probe ((i + 1) .&. mask) else return i
      i <- probe (slot (hashInt k) mask)
      wi cells (16 * i) k
      ri old (16 * j + 8) >>= wi cells (16 * i + 8)
  wi m 16 count
{-# NOINLINE mapGrow #-}

-- Rend l'adresse de la case de la clé, créée avec la valeur 0 si elle manquait (le compte de la table le dit).
mapUpsert :: P -> Int -> IO P
mapUpsert m key = do
  count <- ri m 16
  mask0 <- ri m 8
  when ((count + 1) * 2 > mask0 + 1) (mapGrow m)
  cells <- rp m 0
  mask <- ri m 8
  let go !i = do
        let c = cells `plusPtr` (16 * i)
        k <- ri c 0
        if k == key
          then return c
          else
            if k == -1
              then wi c 0 key >> wi c 8 0 >> wi m 16 (count + 1) >> return c
              else go ((i + 1) .&. mask)
  go (slot (hashInt key) mask)
{-# INLINE mapUpsert #-}

-- Filtre de Bloom par blocs, devant les sondes de semi-jointure : 16 bits par clé, deux bits dans un même mot de
-- 64 bits. Un refus est sûr ; une acceptation se confirme dans la table. Structure de 16 octets : mots, masque.
bloomInit :: P -> P -> Int -> IO ()
bloomInit f a nkeys = do
  let go w = if w * 4 < nkeys then go (2 * w) else w
      wordsN = go 64 :: Int
  bits <- arenaAlloc a (wordsN * 8)
  _ <- c_memset bits 0 (fromIntegral (wordsN * 8))
  wp f 0 bits
  wi f 8 (wordsN - 1)

bloomBits :: Word64 -> Word64
bloomBits h = (1 `unsafeShiftL` fromIntegral (h .&. 63)) .|. (1 `unsafeShiftL` fromIntegral ((h `unsafeShiftR` 6) .&. 63))
{-# INLINE bloomBits #-}

bloomAdd :: P -> Word64 -> IO ()
bloomAdd f h = do
  bits <- rp f 0
  mask <- ri f 8
  let o = 8 * (fromIntegral (h `unsafeShiftR` 12) .&. mask)
  x <- r64 bits o
  w64 bits o (x .|. bloomBits h)

bloomTest :: P -> Word64 -> IO Bool
bloomTest f h = do
  bits <- rp f 0
  mask <- ri f 8
  x <- r64 bits (8 * (fromIntegral (h `unsafeShiftR` 12) .&. mask))
  let m = bloomBits h
  return (x .&. m == m)
{-# INLINE bloomTest #-}

-- Même table pour des clés faites d'un entier et d'une chaîne : la case de 32 octets garde le hachage, l'entier, la
-- position et la longueur de la chaîne, et un compte (32 bits chacun). Hachage nul : case vide. Structure de
-- 40 octets : cases, masque, nombre de clés, arène, octets des chaînes.
smapInit :: P -> P -> Int -> P -> IO ()
smapInit m a cap bytes = do
  cells <- arenaAlloc a (cap * 32)
  _ <- c_memset cells 0 (fromIntegral (cap * 32))
  wp m 0 cells
  wi m 8 (cap - 1)
  wi m 16 0
  wp m 24 a
  wp m 32 bytes

smapGrow :: P -> IO ()
smapGrow m = do
  old <- rp m 0
  oldMask <- ri m 8
  n <- ri m 16
  a <- rp m 24
  bytes <- rp m 32
  smapInit m a (2 * (oldMask + 1)) bytes
  cells <- rp m 0
  mask <- ri m 8
  forN (oldMask + 1) $ \j -> do
    h <- r64 old (32 * j)
    when (h /= 0) $ do
      let probe !i = do
            x <- r64 cells (32 * i)
            if x /= 0 then probe ((i + 1) .&. mask) else return i
      i <- probe (slot h mask)
      void (c_memcpy (cells `plusPtr` (32 * i)) (old `plusPtr` (32 * j)) 32)
  wi m 16 n
{-# NOINLINE smapGrow #-}

smapAdd :: P -> Word64 -> Int -> Int -> Int -> IO ()
smapAdd m hash ikey ref len = do
  n <- ri m 16
  mask0 <- ri m 8
  when ((n + 1) * 2 > mask0 + 1) (smapGrow m)
  cells <- rp m 0
  mask <- ri m 8
  bytes <- rp m 32
  let go !i = do
        let c = cells `plusPtr` (32 * i)
        h <- r64 c 0
        if h == hash
          then do
            ik <- ri c 8
            l <- r32 c 24
            r <- ri c 16
            same <- if ik == ikey && l == len then c_memcmp (bytes `plusPtr` r) (bytes `plusPtr` ref) (fromIntegral len) else return 1
            if same == 0 then r32 c 28 >>= \cnt -> w32 c 28 (cnt + 1) else go ((i + 1) .&. mask)
          else
            if h == 0
              then w64 c 0 hash >> wi c 8 ikey >> wi c 16 ref >> w32 c 24 len >> w32 c 28 1 >> wi m 16 (n + 1)
              else go ((i + 1) .&. mask)
  go (slot hash mask)
{-# INLINE smapAdd #-}

-- ------------------------------------------------------------------------------------------------ sélection, T1
-- 1 si v est entre lo et hi, bornes comprises ; sans branchement.
between :: Int32 -> Int32 -> Int32 -> Int
between (I32# v) (I32# lo) (I32# hi) = I# (geInt32# v lo `andI#` leInt32# v hi)
{-# INLINE between #-}

-- Positions (base + i) des valeurs v[i] comprises entre lo et hi.
selBetween :: Ptr Int32 -> Int -> Int32 -> Int32 -> Int -> Ptr Int32 -> IO Int
selBetween v n lo hi base pos = go 0 0
  where
    go !i !k
      | i >= n = return k
      | otherwise = do
          x <- peekElemOff v i
          pokeElemOff pos k (fromIntegral (base + i))
          go (i + 1) (k + between x lo hi)
{-# INLINE selBetween #-}

-- Parmi n entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi.
keepBetween :: Ptr Int32 -> Ptr Int32 -> Ptr Int32 -> Int -> Int32 -> Int32 -> Ptr Int32 -> Ptr Int32 -> IO Int
keepBetween v posIn payIn n lo hi posOut payOut = go 0 0
  where
    go !i !k
      | i >= n = return k
      | otherwise = do
          x <- peekElemOff v i
          peekElemOff posIn i >>= pokeElemOff posOut k
          peekElemOff payIn i >>= pokeElemOff payOut k
          go (i + 1) (k + between x lo hi)
{-# INLINE keepBetween #-}

-- Agrégation de T1 : un vecteur de n lignes dans le tableau des six groupes (8 mots par groupe : quantité, prix,
-- prix remisé, prix taxé, remise, compte) ; ship non nul : seules comptent les lignes dont la date ne dépasse pas
-- cut (vecteur de sélection dans sel).
t1Aggregate :: P -> Ptr Int32 -> Ptr Int32 -> Ptr Int32 -> Ptr Int32 -> Ptr Int64 -> Ptr Int64 -> Ptr Int32 -> Int32 -> Int -> Ptr Int32 -> IO ()
t1Aggregate agg grp qty ext disc dp ch ship cut n sel
  | ship == nullPtr = forN n add
  | otherwise = do
      k <- selBetween ship n minBound cut 0 sel
      forN k (\j -> peekElemOff sel j >>= add . fromIntegral)
  where
    add :: Int -> IO ()
    add i = do
      g <- peekElemOff grp i
      let o = 64 * fromIntegral g
      q <- peekElemOff qty i
      addAt agg o (fromIntegral q)
      e <- peekElemOff ext i
      addAt agg (o + 8) (fromIntegral e)
      x <- peekElemOff dp i
      addAt agg (o + 16) (fromIntegral x)
      y <- peekElemOff ch i
      addAt agg (o + 24) (fromIntegral y)
      d <- peekElemOff disc i
      addAt agg (o + 32) (fromIntegral d)
      addAt agg (o + 40) 1
    {-# INLINE add #-}

-- ------------------------------------------------------------------------------------------------ partitions
-- Tampons d'un fil : pour chaque partition, une liste de morceaux de CHUNK octets pris dans son arène. Structure :
-- quatre tableaux de NPART adresses (place du prochain tuple, fin du morceau en cours, premier et dernier
-- morceau), la taille d'un tuple, l'arène. Un morceau commence par 64 octets : suivant, octets pris (32 bits).
partsSize, pCur, pEnd, pHead, pTail, pTsize, pArena :: Int
partsSize = 32 * nPart + 64
pCur = 0
pEnd = 8 * nPart
pHead = 16 * nPart
pTail = 24 * nPart
pTsize = 32 * nPart
pArena = 32 * nPart + 8

partsOf :: P -> Int -> P
partsOf base tid = base `plusPtr` (partsSize * tid)
{-# INLINE partsOf #-}

partsInit :: P -> P -> Int -> IO ()
partsInit p a tsize = do
  _ <- c_memset p 0 (fromIntegral (32 * nPart))
  wi p pTsize tsize
  wp p pArena a

partsChunk :: P -> Int -> IO P
partsChunk p k = do
  a <- rp p pArena
  tsize <- ri p pTsize
  c <- arenaAlloc a (64 + chunk)
  wp c 0 nullPtr
  w32 c 8 0
  t <- rp p (pTail + 8 * k)
  if t == nullPtr
    then wp p (pHead + 8 * k) c
    else do
      cur <- rp p (pCur + 8 * k)
      w32 t 8 (cur `minusPtr` (t `plusPtr` 64))
      wp t 0 c
  wp p (pTail + 8 * k) c
  wp p (pCur + 8 * k) (c `plusPtr` 64)
  wp p (pEnd + 8 * k) (c `plusPtr` (64 + chunk `div` tsize * tsize))
  return (c `plusPtr` 64)
{-# NOINLINE partsChunk #-}

-- Rend l'adresse du prochain tuple (de tsize octets) de la partition k.
partsPush :: P -> Int -> Int -> IO P
partsPush p tsize k = do
  t <- rp p (pCur + 8 * k)
  e <- rp p (pEnd + 8 * k)
  t' <- if t == e then partsChunk p k else return t
  wp p (pCur + 8 * k) (t' `plusPtr` tsize)
  return t'
{-# INLINE partsPush #-}

partsClose :: P -> IO ()
partsClose p = forN nPart $ \k -> do
  t <- rp p (pTail + 8 * k)
  when (t /= nullPtr) $ do
    cur <- rp p (pCur + 8 * k)
    w32 t 8 (cur `minusPtr` (t `plusPtr` 64))

partsCount :: P -> Int -> Int -> IO Int
partsCount base nt k = goT 0 0
  where
    goT !t !n
      | t >= nt = return n
      | otherwise = do
          let p = partsOf base t
          tsize <- ri p pTsize
          c <- rp p (pHead + 8 * k)
          goC t tsize c n
    goC !t !tsize !c !n
      | c == nullPtr = goT (t + 1) n
      | otherwise = do
          used <- r32 c 8
          next <- rp c 0
          goC t tsize next (n + used `div` tsize)

-- Parcours des tuples (de tsize octets) de la partition k dans les tampons de tous les fils ; un entier accompagne
-- le parcours et en ressort. Au niveau spécialisé, ahead reçoit le tuple qui sera lu aheadTuples tuples plus tard,
-- pour précharger ce qu'il touchera.
aheadTuples :: Int
aheadTuples = 16

noAhead :: P -> IO ()
noAhead _ = return ()
{-# INLINE noAhead #-}

partsFold :: P -> Int -> Int -> Int -> Int -> (P -> IO ()) -> (Int -> P -> IO Int) -> IO Int
partsFold base nt k tsize acc0 ahead body = goT 0 acc0
  where
    goT !t !acc
      | t >= nt = return acc
      | otherwise = rp (partsOf base t) (pHead + 8 * k) >>= \c -> goC t c acc
    goC !t !c !acc
      | c == nullPtr = goT (t + 1) acc
      | otherwise = do
          used <- r32 c 8
          acc' <- goP (c `plusPtr` 64) (c `plusPtr` (64 + used)) acc
          next <- rp c 0
          goC t next acc'
    goP !p !e !acc
      | p >= e = return acc
      | otherwise = do
          let far = p `plusPtr` (aheadTuples * tsize)
          when (special && far < e) (ahead far)
          body acc p >>= goP (p `plusPtr` tsize) e
{-# INLINE partsFold #-}

partsEach :: P -> Int -> Int -> Int -> (P -> IO ()) -> IO ()
partsEach base nt k tsize body = void (partsFold base nt k tsize 0 noAhead (\acc p -> body p >> return acc))
{-# INLINE partsEach #-}

partsEachAhead :: P -> Int -> Int -> Int -> (P -> IO ()) -> (P -> IO ()) -> IO ()
partsEachAhead base nt k tsize ahead body = void (partsFold base nt k tsize 0 ahead (\acc p -> body p >> return acc))
{-# INLINE partsEachAhead #-}

-- Précharge la case où commence la sonde d'une clé dans une table.
prefetchCell :: P -> Int -> IO ()
prefetchCell m key = do
  cells <- rp m 0
  mask <- ri m 8
  prefetch (cells `plusPtr` (16 * slot (hashInt key) mask))
{-# INLINE prefetchCell #-}

-- Liste d'entiers de 64 bits dans une arène. Structure de 32 octets : valeurs, nombre, capacité, arène.
listInit :: P -> P -> IO ()
listInit l a = wp l 0 nullPtr >> wi l 8 0 >> wi l 16 0 >> wp l 24 a

listPush :: P -> Int -> IO ()
listPush l x = do
  n <- ri l 8
  cap <- ri l 16
  when (n == cap) $ do
    a <- rp l 24
    old <- rp l 0
    let cap' = if cap /= 0 then 2 * cap else 1024
    v <- arenaAlloc a (cap' * 8)
    when (n /= 0) (void (c_memcpy v old (fromIntegral (n * 8))))
    wp l 0 v
    wi l 16 cap'
  v <- rp l 0
  wi v (8 * n) x
  wi l 8 (n + 1)
{-# INLINE listPush #-}

listLen :: P -> IO Int
listLen l = ri l 8

listGet :: P -> Int -> IO Int
listGet l i = rp l 0 >>= \v -> ri v (8 * i)

-- Structures d'un fil rangées côte à côte, une ligne de cache chacune.
perThread :: P -> Int -> P
perThread base tid = base `plusPtr` (64 * tid)
{-# INLINE perThread #-}

-- ------------------------------------------------------------------------------------------------ résultat
out :: Env -> String -> IO ()
out env s = modifyIORef' (eRes env) (BC.pack s :)

outBytes :: Env -> P -> Int -> IO ()
outBytes env p n = B.packCStringLen (castPtr p, n) >>= \b -> modifyIORef' (eRes env) (b :)

fnv1a :: B.ByteString -> Word64
fnv1a = B.foldl' (\h c -> (h `xor` fromIntegral c) * 0x100000001B3) 0xCBF29CE484222325

-- ------------------------------------------------------------------------------------------------ dates
daysFromCivil :: Int -> Int -> Int -> Int  -- jours depuis le 1er janvier 1970
daysFromCivil year m d = era * 146097 + doe - 719468
  where
    y = if m <= 2 then year - 1 else year
    era = (if y >= 0 then y else y - 399) `quot` 400
    yoe = y - era * 400
    doy = (153 * (m + (if m > 2 then -3 else 9)) + 2) `quot` 5 + d - 1
    doe = yoe * 365 + yoe `quot` 4 - yoe `quot` 100 + doy

yearOf :: Ptr Int32 -> Int -> IO Int
yearOf starts days = go (days `quot` 366)
  where
    go !y = do
      next <- peekElemOff starts (y + 1)
      if fromIntegral next <= days then go (y + 1) else return (1970 + y)
{-# INLINE yearOf #-}

-- ------------------------------------------------------------------------------------------------ sous-chaînes
-- Lignes d'un bloc de chaînes qui contiennent l'aiguille (2 octets au moins) : les octets du bloc sont parcourus
-- d'un trait, par mots de 8 octets ; un mot est candidat si, à une même position, il porte le premier octet de
-- l'aiguille et le mot décalé de sa longueur moins un porte le dernier. Une occurrence compte si elle tient dans
-- une ligne, et une ligne compte une fois.
zeroBytes :: Word64 -> Word64  -- bit de poids fort de chaque octet nul de x, exactement
zeroBytes x = complement (((x .&. low) + low) .|. x) .&. 0x8080808080808080
  where
    low = 0x7F7F7F7F7F7F7F7F
{-# INLINE zeroBytes #-}

searchBlock :: P -> Int -> Ptr Int32 -> P -> Int -> Ptr Int32 -> IO Int
searchBlock buf nbytes len needle m rows = withSkipBuffer $ \skipBuf -> do
  n0 <- r8 needle 0
  n1 <- r8 needle (m - 1)
  rowEnd0 <- if nbytes /= 0 then fromIntegral <$> peekElemOff len 0 else return 0
  let first = 0x0101010101010101 * fromIntegral n0 :: Word64
      lastB = 0x0101010101010101 * fromIntegral n1 :: Word64
      stop = if nbytes >= m then nbytes - m + 1 else 0  -- positions de départ possibles : [0, stop)
      -- niveau spécialisé : les positions sans candidate sont sautées par registres entiers, jusqu'au mot où est la
      -- première candidate ; la suite est la même aux deux niveaux
      scan !i !r !k !rowEnd
        | special = searchSkip buf i m nbytes n0 n1 skipBuf >>= \j -> scanW j r k rowEnd
        | otherwise = scanW i r k rowEnd
      -- boucle serrée sur les mots sans candidate
      scanW !i !r !k !rowEnd
        | i + 8 <= stop = do
            a <- r64 buf i
            b <- r64 buf (i + m - 1)
            let cand = zeroBytes ((a `xor` first) .|. (b `xor` lastB))
            if cand == 0 then scanW (i + 8) r k rowEnd else check i (i + 8) cand r k rowEnd
        | i < stop = tailCand i i 0 >>= \cand -> check i (i + 8) cand r k rowEnd
        | otherwise = return k
      -- fin du bloc : moins de 8 positions, octet par octet
      tailCand !i !j !cand
        | j >= stop = return cand
        | otherwise = do
            a <- r8 buf j
            b <- r8 buf (j + m - 1)
            tailCand i (j + 1) (if a == n0 && b == n1 then cand .|. (0x80 `unsafeShiftL` (8 * (j - i))) else cand)
      -- candidates d'un mot, de la plus basse à la plus haute
      check !i !next !cand !r !k !rowEnd
        | cand == 0 = scan next r k rowEnd
        | otherwise = do
            let at = i + (countTrailingZeros cand `unsafeShiftR` 3)  -- un bit candidat par octet : rang du bit / 8
                cand' = cand .&. (cand - 1)
            d <- c_memcmp (buf `plusPtr` (at + 1)) (needle `plusPtr` 1) (fromIntegral (m - 2))
            if d /= 0 then check i next cand' r k rowEnd else found i next cand' r k rowEnd at
      -- occurrence à la position at : avance jusqu'à sa ligne ; elle compte si elle y tient en entier
      found !i !next !cand !r !k !rowEnd !at
        | rowEnd <= at = peekElemOff len (r + 1) >>= \l -> found i next cand (r + 1) k (rowEnd + fromIntegral l) at
        | at + m <= rowEnd = pokeElemOff rows k (fromIntegral r) >> scan rowEnd r (k + 1) rowEnd  -- la suite de la ligne est sautée
        | otherwise = check i next cand r k rowEnd
  scan 0 0 0 rowEnd0

-- Longueurs d'un bloc de chaînes (dans len) ; rend le nombre de ses octets.
blockLengths :: Col -> Int -> Ptr Int32 -> IO Int
blockLengths c b len = do
  n <- eCount c b
  unpack c b 0 n len
  let go !i !total
        | i >= n = return total
        | otherwise = peekElemOff len i >>= \l -> go (i + 1) (total + fromIntegral l)
  go 0 0

-- ------------------------------------------------------------------------------------------------ dix premiers
-- Structure d'un fil : dix entrées de 32 octets (compte et longueur sur 32 bits, entier, position), puis leur nombre.
topSize :: Int
topSize = 384

-- Ordre : compte décroissant, entier croissant, chaîne croissante. Le groupe vient-il avant l'entrée i ?
topBefore :: P -> P -> Int -> Int -> Int -> Int -> Int -> IO Bool
topBefore bytes t count len ikey ref i = do
  let e = t `plusPtr` (32 * i)
  c <- r32 e 0
  if count /= c
    then return (count > c)
    else do
      ik <- ri e 8
      if ikey /= ik
        then return (ikey < ik)
        else do
          l <- r32 e 4
          r <- ri e 16
          d <- c_memcmp (bytes `plusPtr` ref) (bytes `plusPtr` r) (fromIntegral (min len l))
          return (if d /= 0 then d < 0 else len < l)

topAdd :: P -> P -> Int -> Int -> Int -> Int -> IO ()
topAdd bytes t count len ikey ref = do
  n <- ri t 320
  full <- if n == 10 then not <$> topBefore bytes t count len ikey ref 9 else return False
  unless full $ do
    when (n < 10) (wi t 320 (n + 1))
    let shift !i
          | i > 0 = do
              before <- topBefore bytes t count len ikey ref (i - 1)
              if before then c_memcpy (t `plusPtr` (32 * i)) (t `plusPtr` (32 * (i - 1))) 32 >> shift (i - 1) else return i
          | otherwise = return i
    i <- shift (if n < 10 then n else 9)
    let e = t `plusPtr` (32 * i)
    w32 e 0 count
    w32 e 4 len
    wi e 8 ikey
    wi e 16 ref
{-# INLINE topAdd #-}

-- ================================================================================================ T1 (TPC-H Q1)
t1Open :: Env -> IO (IO ())
t1Open env = do
  ship <- colOpen env "lineitem" "l_shipdate"
  rf <- colOpen env "lineitem" "l_returnflag"
  ls <- colOpen env "lineitem" "l_linestatus"
  qty <- colOpen env "lineitem" "l_quantity"
  ext <- colOpen env "lineitem" "l_extendedprice"
  disc <- colOpen env "lineitem" "l_discount"
  tax <- colOpen env "lineitem" "l_tax"
  aggs <- structs (384 * maxT)  -- six groupes de 64 octets par fil
  let cut = daysFromCivil 1998 9 2
      task tid = do
        let s = scratchOf env tid
            agg = aggs `plusPtr` (384 * tid)
        _ <- c_memset agg 0 384
        forMorsels env $ \b -> do
          lo <- eMin ship b
          when (lo <= cut) $ do                -- sinon : bloc exclu par sa carte de zones
            hi <- eMax ship b
            count <- eCount ship b
            let allRows = hi <= cut            -- bloc retenu en entier : le filtre n'est pas évalué
            forVectors count $ \st n -> do
              unpack rf b st n (sA s)
              unpack ls b st n (sB s)
              unpack qty b st n (sC s)
              unpack ext b st n (sD s)
              unpack disc b st n (sE s)
              unpack tax b st n (sF s)
              forN n $ \i -> do
                d <- peekElemOff (sD s) i
                e <- peekElemOff (sE s) i
                pokeElemOff (sX s) i (fromIntegral d * fromIntegral (100 - e))
              forN n $ \i -> do
                x <- peekElemOff (sX s) i
                f <- peekElemOff (sF s) i
                pokeElemOff (sY s) i (x * fromIntegral (100 + f))
              forN n $ \i -> do
                a <- peekElemOff (sA s) i
                c <- peekElemOff (sB s) i
                pokeElemOff (sG s) i (a * 2 + c)
              shipV <- if allRows then return nullPtr else unpack ship b st n (sPos s) >> return (sPos s)
              t1Aggregate agg (sG s) (sC s) (sD s) (sE s) (sX s) (sY s) shipV (fromIntegral cut) n (sSel s)
  return $ do
    counterSet (eCounter env) (cNblocks ship)
    run env task
    forM_ [0 .. 5] $ \g -> do
      sums <- forM [0 .. 5] $ \j -> sum <$> forM [0 .. eNt env - 1] (\t -> ri aggs (384 * t + 64 * g + 8 * j))
      when (sums !! 5 /= 0) $ do
        (p1, n1) <- dictEntry rf (g `div` 2)
        (p2, n2) <- dictEntry ls (g `mod` 2)
        outBytes env p1 n1
        out env "|"
        outBytes env p2 n2
        out env (concatMap (\v -> '|' : show v) sums ++ "\n")

-- ================================================================================================ T6 (TPC-H Q6)
t6Open :: Env -> IO (IO ())
t6Open env = do
  ship <- colOpen env "lineitem" "l_shipdate"
  disc <- colOpen env "lineitem" "l_discount"
  qty <- colOpen env "lineitem" "l_quantity"
  ext <- colOpen env "lineitem" "l_extendedprice"
  sums <- structs (64 * maxT)
  let lo = daysFromCivil 1994 1 1
      hi = daysFromCivil 1995 1 1
      task tid = do
        let s = scratchOf env tid
            total = perThread sums tid
        wi total 0 0
        forMorsels env $ \b -> do
          mn <- eMin ship b
          mx <- eMax ship b
          when (mx >= lo && mn < hi) $ do
            count <- eCount ship b
            forVectors count $ \st n -> do
              unpack ship b st n (sA s)
              k <- selBetween (sA s) n (fromIntegral lo) (fromIntegral (hi - 1)) st (sPos s)
              when (k > 0) $ do
                unpackSel disc b (sPos s) k (sB s) (sTmp s)
                k2 <- keepBetween (sB s) (sPos s) (sB s) k 5 7 (sSel s) (sC s)
                when (k2 > 0) $ do
                  unpackSel qty b (sSel s) k2 (sD s) (sTmp s)
                  k3 <- keepBetween (sD s) (sSel s) (sC s) k2 minBound 2399 (sSel2 s) (sE s)
                  when (k3 > 0) $ do
                    unpackSel ext b (sSel2 s) k3 (sF s) (sTmp s)
                    let go !i !acc
                          | i >= k3 = return acc
                          | otherwise = do
                              f <- peekElemOff (sF s) i
                              e <- peekElemOff (sE s) i
                              go (i + 1) (acc + fromIntegral f * fromIntegral e)
                    go 0 0 >>= addTo total
  return $ do
    counterSet (eCounter env) (cNblocks ship)
    run env task
    total <- sum <$> forM [0 .. eNt env - 1] (\t -> ri (perThread sums t) 0)
    out env (show total ++ "\n")

-- ================================================================================================ T9 (TPC-H Q9)
-- 1. part : noms qui contiennent « green » -> ensemble de pièces (table et filtre de Bloom) ;
-- 2. partsupp : lignes de ces pièces -> (pièce, fournisseur) -> coût ; 3. supplier -> nation ;
-- 4. lineitem : lignes de ces pièces, montant et nation, réparties par commande ;
-- 5. orders : (commande, date) réparties de même ; 6. par partition : table des lignes de lineitem, sondée par les
--    commandes ; agrégat par nation et année.
-- Tuple de lineitem, 16 octets : commande, nation (32 bits chacune), montant. Tuple de orders, 8 octets : commande,
-- date.

-- Positions (dans le bloc) et clés des lignes d'un vecteur dont la clé est dans un ensemble (table et filtre).
semi :: P -> P -> Ptr Int32 -> Int -> Int -> Ptr Int32 -> Ptr Int32 -> IO Int
semi set flt key n st pos keys = go 0 0
  where
    go !i !k
      | i >= n = return k
      | otherwise = do
          x <- peekElemOff key i
          let kx = fromIntegral x :: Int
              h = hashInt kx
          maybeIn <- bloomTest flt h
          found <- if maybeIn then (/= nullPtr) <$> mapFindH set kx h else return False
          if found
            then pokeElemOff pos k (fromIntegral (st + i)) >> pokeElemOff keys k x >> go (i + 1) (k + 1)
            else go (i + 1) k
{-# INLINE semi #-}

t9Open :: Env -> IO (IO ())
t9Open env = do
  pPartkey <- colOpen env "part" "p_partkey"
  pName <- colOpen env "part" "p_name"
  psPartkey <- colOpen env "partsupp" "ps_partkey"
  psSuppkey <- colOpen env "partsupp" "ps_suppkey"
  psCost <- colOpen env "partsupp" "ps_supplycost"
  sSuppkey <- colOpen env "supplier" "s_suppkey"
  sNationkey <- colOpen env "supplier" "s_nationkey"
  nNationkey <- colOpen env "nation" "n_nationkey"
  nName <- colOpen env "nation" "n_name"
  lPartkey <- colOpen env "lineitem" "l_partkey"
  lSuppkey <- colOpen env "lineitem" "l_suppkey"
  lOrderkey <- colOpen env "lineitem" "l_orderkey"
  lQty <- colOpen env "lineitem" "l_quantity"
  lExt <- colOpen env "lineitem" "l_extendedprice"
  lDisc <- colOpen env "lineitem" "l_discount"
  oOrderkey <- colOpen env "orders" "o_orderkey"
  oOrderdate <- colOpen env "orders" "o_orderdate"
  l1s <- structs (64 * maxT)  -- listes des fils
  l2s <- structs (64 * maxT)
  aggs <- structs (64 * maxT)
  maps <- structs (64 * maxT)
  shared <- structs (64 * 4)
  let part = shared
      ps = shared `plusPtr` 64
      supp = shared `plusPtr` 128
      fpart = shared `plusPtr` 192
      nt = eNt env
      a0 = arenaOf env 0
      ctr = eCounter env
      green = Ptr "green"# :: P
      partTask tid = do
        let s = scratchOf env tid
            l1 = perThread l1s tid
        listInit l1 (arenaOf env tid)
        forMorsels env $ \b -> do
          nbytes <- blockLengths pName b (sLen s)
          off <- eAuxOff pName b
          k <- searchBlock (cAux pName `plusPtr` off) nbytes (sLen s) green 5 (sRows s)
          let go !i
                | i >= k = return ()
                | otherwise = do
                    let n = min (k - i) vec
                    unpackSel pPartkey b (sRows s `plusPtr` (4 * i)) n (sA s) (sTmp s)
                    forN n (\j -> peekElemOff (sA s) j >>= listPush l1 . fromIntegral)
                    go (i + vec)
          go 0
      psTask tid = do
        let s = scratchOf env tid
            l1 = perThread l1s tid
            l2 = perThread l2s tid
        listInit l1 (arenaOf env tid)
        listInit l2 (arenaOf env tid)
        forMorsels env $ \b -> do
          count <- eCount psPartkey b
          forVectors count $ \st n -> do
            unpack psPartkey b st n (sA s)
            k <- semi part fpart (sA s) n st (sPos s) (sB s)
            when (k > 0) $ do
              unpackSel psSuppkey b (sPos s) k (sC s) (sTmp s)
              unpackSel psCost b (sPos s) k (sD s) (sTmp s)
              forN k $ \i -> do
                pk <- peekElemOff (sB s) i
                sk <- peekElemOff (sC s) i
                cost <- peekElemOff (sD s) i
                listPush l1 ((fromIntegral pk `unsafeShiftL` 32) .|. fromIntegral sk)
                listPush l2 (fromIntegral cost)
      lineTask tid = do
        let s = scratchOf env tid
            p = partsOf (eParts env) tid
        partsInit p (arenaOf env tid) 16
        forMorsels env $ \b -> do
          count <- eCount lPartkey b
          forVectors count $ \st n -> do
            unpack lPartkey b st n (sA s)
            k <- semi part fpart (sA s) n st (sPos s) (sB s)
            when (k > 0) $ do
              unpackSel lSuppkey b (sPos s) k (sC s) (sTmp s)
              unpackSel lOrderkey b (sPos s) k (sD s) (sTmp s)
              unpackSel lQty b (sPos s) k (sE s) (sTmp s)
              unpackSel lExt b (sPos s) k (sF s) (sTmp s)
              unpackSel lDisc b (sPos s) k (sG s) (sTmp s)
              when special $ forN k $ \i -> do  -- les cases des deux tables sont préchargées pour tout le vecteur
                pk <- peekElemOff (sB s) i
                sk <- fromIntegral <$> peekElemOff (sC s) i
                prefetchCell ps ((fromIntegral pk `unsafeShiftL` 32) .|. sk)
                prefetchCell supp sk
              forN k $ \i -> do
                pk <- peekElemOff (sB s) i
                sk <- fromIntegral <$> peekElemOff (sC s) i
                okey <- peekElemOff (sD s) i
                qv <- peekElemOff (sE s) i
                ev <- peekElemOff (sF s) i
                dv <- peekElemOff (sG s) i
                cost <- mapFind ps ((fromIntegral pk `unsafeShiftL` 32) .|. sk) >>= \c -> ri c 8
                nation <- mapFind supp sk >>= \c -> ri c 8
                t <- partsPush p 16 (partOf (hashInt (fromIntegral okey)))
                pokeByteOff t 0 okey
                w32 t 4 nation
                wi t 8 (fromIntegral ev * (100 - fromIntegral dv) - cost * fromIntegral qv)
        partsClose p
      ordersTask tid = do
        let s = scratchOf env tid
            p = partsOf (eParts2 env) tid
        partsInit p (arenaOf env tid) 8
        forMorsels env $ \b -> do
          count <- eCount oOrderkey b
          forVectors count $ \st n -> do
            unpack oOrderkey b st n (sA s)
            unpack oOrderdate b st n (sB s)
            forN n (\i -> peekElemOff (sA s) i >>= pokeElemOff (sH s) i . hashInt . fromIntegral)
            forN n $ \i -> do
              h <- peekElemOff (sH s) i
              t <- partsPush p 8 (partOf h)
              peekElemOff (sA s) i >>= pokeByteOff t 0
              peekElemOff (sB s) i >>= pokeByteOff t 4
        partsClose p
      joinTask tid = do
        let a = arenaOf env tid
            agg = perThread aggs tid
            m = perThread maps tid
        mapInit agg a 1024
        forMorsels env $ \k -> do
          n <- partsCount (eParts env) nt k
          when (n > 0) $ do
            tu <- arenaAlloc a (n * 16)
            next <- arenaAlloc a (n * 4)
            -- commande -> rang de son dernier tuple ; next chaîne les tuples d'une même commande
            mapInit m a (pow2For n)
            _ <- partsFold (eParts env) nt k 16 0 noAhead $ \i t -> do
              okey <- r32 t 0
              before <- ri m 16
              c <- mapUpsert m okey
              after <- ri m 16
              r64 t 0 >>= w64 tu (16 * i)
              r64 t 8 >>= w64 tu (16 * i + 8)
              prev <- if after /= before then return (-1) else ri c 8
              w32 next (4 * i) prev
              wi c 8 i
              return (i + 1)
            partsEachAhead (eParts2 env) nt k 8 (\far -> r32 far 0 >>= prefetchCell m) $ \o -> do
              okey <- r32 o 0
              c <- mapFind m okey
              when (c /= nullPtr) $ do
                date <- r32 o 4
                year <- yearOf (eYears env) date
                let chain !j
                      | j < 0 = return ()
                      | otherwise = do
                          nation <- r32 tu (16 * j + 4)
                          amount <- ri tu (16 * j + 8)
                          cell <- mapUpsert agg ((nation `unsafeShiftL` 16) .|. year)
                          addTo (cell `plusPtr` 8) amount
                          r32 next (4 * j) >>= chain
                ri c 8 >>= chain
  return $ do
    let s = scratchOf env 0
    counterSet ctr (cNblocks pName)
    run env partTask
    n1 <- sum <$> forM [0 .. nt - 1] (listLen . perThread l1s)
    mapInit part a0 (pow2For n1)
    bloomInit fpart a0 n1
    forM_ [0 .. nt - 1] $ \t -> do
      let l = perThread l1s t
      len <- listLen l
      forN len $ \i -> do
        key <- listGet l i
        _ <- mapUpsert part key
        bloomAdd fpart (hashInt key)
    counterSet ctr (cNblocks psPartkey)
    run env psTask
    n2 <- sum <$> forM [0 .. nt - 1] (listLen . perThread l1s)
    mapInit ps a0 (pow2For n2)
    forM_ [0 .. nt - 1] $ \t -> do
      let l1 = perThread l1s t
          l2 = perThread l2s t
      len <- listLen l1
      forN len $ \i -> do
        key <- listGet l1 i
        cost <- listGet l2 i
        c <- mapUpsert ps key
        wi c 8 cost
    mapInit supp a0 (pow2For (cNrows sSuppkey))
    forM_ [0 .. cNblocks sSuppkey - 1] $ \b -> do
      count <- eCount sSuppkey b
      forVectors count $ \st m -> do
        unpack sSuppkey b st m (sA s)
        unpack sNationkey b st m (sB s)
        forN m $ \i -> do
          key <- peekElemOff (sA s) i
          nation <- peekElemOff (sB s) i
          c <- mapUpsert supp (fromIntegral key)
          wi c 8 (fromIntegral nation)
    counterSet ctr (cNblocks lPartkey)
    run env lineTask
    counterSet ctr (cNblocks oOrderkey)
    run env ordersTask
    counterSet ctr nPart
    run env joinTask
    -- fusion ; nation -> nom ; tri par nom puis année décroissante
    total <- structs 64
    mapInit total a0 1024
    forM_ [0 .. nt - 1] $ \t -> do
      let m = perThread aggs t
      cells <- rp m 0
      mask <- ri m 8
      forN (mask + 1) $ \j -> do
        key <- ri cells (16 * j)
        when (key /= -1) $ do
          v <- ri cells (16 * j + 8)
          c <- mapUpsert total key
          addTo (c `plusPtr` 8) v
    nat <- structs 64
    mapInit nat a0 64
    unpack nNationkey 0 0 (cNrows nNationkey) (sA s)
    unpack nName 0 0 (cNrows nName) (sB s)
    forN (cNrows nNationkey) $ \i -> do
      key <- peekElemOff (sA s) i
      code <- peekElemOff (sB s) i
      c <- mapUpsert nat (fromIntegral key)
      wi c 8 (fromIntegral code)
    cells <- rp total 0
    mask <- ri total 8
    rows <- fmap concat $ forM [0 .. mask] $ \j -> do
      key <- ri cells (16 * j)
      if key == -1
        then return []
        else do
          v <- ri cells (16 * j + 8)
          code <- mapFind nat (key `unsafeShiftR` 16) >>= \c -> ri c 8
          (p, n) <- dictEntry nName code
          name <- B.packCStringLen (castPtr p, n)
          return [(name, key .&. 0xFFFF, v)]
    let order (n1', y1, _) (n2', y2, _) = compare n1' n2' <> compare y2 y1
    forM_ (sortBy order rows) $ \(name, year, v) -> do
      modifyIORef' (eRes env) (name :)
      out env ("|" ++ show year ++ "|" ++ show v ++ "\n")

-- ================================================================================================ T18 (TPC-H Q18)
-- Tuple de lineitem, 8 octets : commande, quantité (32 bits chacune).
data T18Row = T18Row { rOkey, rCust, rDate, rPrice, rSum :: !Int, rName :: !P, rLen :: !Int }

t18Open :: Env -> IO (IO ())
t18Open env = do
  lOrderkey <- colOpen env "lineitem" "l_orderkey"
  lQty <- colOpen env "lineitem" "l_quantity"
  oOrderkey <- colOpen env "orders" "o_orderkey"
  oCustkey <- colOpen env "orders" "o_custkey"
  oOrderdate <- colOpen env "orders" "o_orderdate"
  oTotalprice <- colOpen env "orders" "o_totalprice"
  cCustkey <- colOpen env "customer" "c_custkey"
  cName <- colOpen env "customer" "c_name"
  l1s <- structs (64 * maxT)
  l2s <- structs (64 * maxT)
  l3s <- structs (64 * maxT)
  l4s <- structs (64 * maxT)
  sumsMaps <- structs (64 * maxT)
  maps <- structs (64 * maxT)
  shared <- structs (64 * 4)
  let big = shared
      cust = shared `plusPtr` 64
      fbig = shared `plusPtr` 128
      fcust = shared `plusPtr` 192
      nt = eNt env
      a0 = arenaOf env 0
      ctr = eCounter env
      scatterTask tid = do  -- lineitem réparti par commande
        let s = scratchOf env tid
            p = partsOf (eParts env) tid
        partsInit p (arenaOf env tid) 8
        forMorsels env $ \b -> do
          count <- eCount lOrderkey b
          forVectors count $ \st n -> do
            unpack lOrderkey b st n (sA s)
            unpack lQty b st n (sB s)
            forN n (\i -> peekElemOff (sA s) i >>= pokeElemOff (sH s) i . hashInt . fromIntegral)
            forN n $ \i -> do
              h <- peekElemOff (sH s) i
              t <- partsPush p 8 (partOf h)
              peekElemOff (sA s) i >>= pokeByteOff t 0
              peekElemOff (sB s) i >>= pokeByteOff t 4
        partsClose p
      aggTask tid = do  -- une partition : somme par commande ; garde celles de plus de 300 unités
        let a = arenaOf env tid
            l1 = perThread l1s tid
            m = perThread maps tid
        listInit l1 a
        forMorsels env $ \k -> do
          n <- partsCount (eParts env) nt k
          mapInit m a (pow2Start n)
          partsEachAhead (eParts env) nt k 8 (\far -> r32 far 0 >>= prefetchCell m) $ \t -> do
            key <- r32 t 0
            qty <- r32 t 4
            c <- mapUpsert m key
            addTo (c `plusPtr` 8) qty
          cells <- rp m 0
          mask <- ri m 8
          forN (mask + 1) $ \j -> do
            key <- ri cells (16 * j)
            v <- ri cells (16 * j + 8)
            when (key /= -1 && v > 30000) (listPush l1 key)
      ordersTask tid = do  -- commandes retenues : client, date, prix
        let s = scratchOf env tid
            a = arenaOf env tid
            l1 = perThread l1s tid
            l2 = perThread l2s tid
            l3 = perThread l3s tid
            l4 = perThread l4s tid
        mapM_ (`listInit` a) [l1, l2, l3, l4]
        forMorsels env $ \b -> do
          count <- eCount oOrderkey b
          forVectors count $ \st n -> do
            unpack oOrderkey b st n (sA s)
            k <- semi big fbig (sA s) n st (sPos s) (sB s)
            when (k > 0) $ do
              unpackSel oCustkey b (sPos s) k (sC s) (sTmp s)
              unpackSel oOrderdate b (sPos s) k (sD s) (sTmp s)
              unpackSel oTotalprice b (sPos s) k (sE s) (sTmp s)
              forN k $ \i -> do
                peekElemOff (sB s) i >>= listPush l1 . fromIntegral
                peekElemOff (sC s) i >>= listPush l2 . fromIntegral
                peekElemOff (sD s) i >>= listPush l3 . fromIntegral
                peekElemOff (sE s) i >>= listPush l4 . fromIntegral
      custTask tid = do  -- clients de ces commandes : position et longueur de leur nom
        let s = scratchOf env tid
            a = arenaOf env tid
            l1 = perThread l1s tid
            l2 = perThread l2s tid
            l3 = perThread l3s tid
        mapM_ (`listInit` a) [l1, l2, l3]
        forMorsels env $ \b -> do
          count <- eCount cCustkey b
          pos0 <- eAuxOff cName b
          let vectors !st !pos
                | st >= count = return ()
                | otherwise = do
                    let n = min (count - st) vec
                    unpack cCustkey b st n (sA s)
                    unpack cName b st n (sB s)
                    let rowsLoop !i !p
                          | i >= n = return p
                          | otherwise = do
                              key <- fromIntegral <$> peekElemOff (sA s) i
                              len <- fromIntegral <$> peekElemOff (sB s) i
                              let h = hashInt key
                              maybeIn <- bloomTest fcust h
                              found <- if maybeIn then (/= nullPtr) <$> mapFindH cust key h else return False
                              when found (listPush l1 key >> listPush l2 p >> listPush l3 len)
                              rowsLoop (i + 1) (p + len)
                    rowsLoop 0 pos >>= vectors (st + vec)
          vectors 0 pos0
      sumTask tid = do  -- lineitem des commandes retenues : somme des quantités
        let s = scratchOf env tid
            m = perThread sumsMaps tid
        mapInit m (arenaOf env tid) 1024
        forMorsels env $ \b -> do
          count <- eCount lOrderkey b
          forVectors count $ \st n -> do
            unpack lOrderkey b st n (sA s)
            k <- semi big fbig (sA s) n st (sPos s) (sB s)
            when (k > 0) $ do
              unpackSel lQty b (sPos s) k (sC s) (sTmp s)
              forN k $ \i -> do
                key <- peekElemOff (sB s) i
                qty <- peekElemOff (sC s) i
                c <- mapUpsert m (fromIntegral key)
                addTo (c `plusPtr` 8) (fromIntegral qty)
  return $ do
    -- 1. et 2. agrégation de lineitem par commande ; 3. commandes de plus de 300 unités
    counterSet ctr (cNblocks lOrderkey)
    run env scatterTask
    counterSet ctr nPart
    run env aggTask
    n <- sum <$> forM [0 .. nt - 1] (listLen . perThread l1s)
    mapInit big a0 (pow2For n)
    bloomInit fbig a0 n
    forM_ [0 .. nt - 1] $ \t -> do
      let l = perThread l1s t
      len <- listLen l
      forN len $ \i -> do
        key <- listGet l i
        _ <- mapUpsert big key
        bloomAdd fbig (hashInt key)
    -- 4. leurs lignes dans orders
    counterSet ctr (cNblocks oOrderkey)
    run env ordersTask
    mapInit cust a0 (pow2For n)
    bloomInit fcust a0 n
    rows0 <- fmap concat $ forM [0 .. nt - 1] $ \t -> do
      len <- listLen (perThread l1s t)
      forM [0 .. len - 1] $ \i -> do
        okey <- listGet (perThread l1s t) i
        ck <- listGet (perThread l2s t) i
        date <- listGet (perThread l3s t) i
        price <- listGet (perThread l4s t) i
        _ <- mapUpsert cust ck
        bloomAdd fcust (hashInt ck)
        return (T18Row okey ck date price 0 nullPtr 0)
    -- 5. leurs clients ; 6. leurs lignes dans lineitem
    counterSet ctr (cNblocks cCustkey)
    run env custTask
    namePos <- structs 64  -- client -> position de son nom ; sa longueur est dans une seconde table
    nameLen <- structs 64
    mapInit namePos a0 (pow2For n)
    mapInit nameLen a0 (pow2For n)
    forM_ [0 .. nt - 1] $ \t -> do
      len <- listLen (perThread l1s t)
      forN len $ \i -> do
        key <- listGet (perThread l1s t) i
        pos <- listGet (perThread l2s t) i
        l <- listGet (perThread l3s t) i
        mapUpsert namePos key >>= \c -> wi c 8 pos
        mapUpsert nameLen key >>= \c -> wi c 8 l
    counterSet ctr (cNblocks lOrderkey)
    run env sumTask
    rows <- forM rows0 $ \r -> do
      parts <- forM [0 .. nt - 1] $ \t -> do
        c <- mapFind (perThread sumsMaps t) (rOkey r)
        if c /= nullPtr then ri c 8 else return 0
      pos <- mapFind namePos (rCust r) >>= \c -> ri c 8
      l <- mapFind nameLen (rCust r) >>= \c -> ri c 8
      return r { rSum = sum parts, rName = cAux cName `plusPtr` pos, rLen = l }
    -- prix décroissant, date, commande
    let order x y = compare (rPrice y) (rPrice x) <> compare (rDate x) (rDate y) <> compare (rOkey x) (rOkey y)
    forM_ (take 100 (sortBy order rows)) $ \r -> do
      outBytes env (rName r) (rLen r)
      out env (concatMap (\v -> '|' : show v) [rCust r, rOkey r, rDate r, rPrice r, rSum r] ++ "\n")

-- ================================================================================================ TS (tri de orders)
-- Ordre : prix décroissant, date, clé de commande. Tuple de 16 octets : clé de tri (écart au prix maximal sur les
-- bits hauts, date sur les 16 bits bas), puis clé de commande.
tsRanks :: Int
tsRanks = 10000  -- rangs par ligne du résultat

tsLess :: Int -> Int -> Int -> Int -> Bool  -- ordre de deux tuples donnés par leurs champs
tsLess ka oa kb ob = ka < kb || (ka == kb && oa < ob)
{-# INLINE tsLess #-}

tsSwapIf :: P -> P -> IO ()  -- échange les deux tuples si le premier est avant le second
tsSwapIf x y = do
  kx <- ri x 0
  ox <- ri x 8
  ky <- ri y 0
  oy <- ri y 8
  when (tsLess kx ox ky oy) $ wi x 0 ky >> wi x 8 oy >> wi y 0 kx >> wi y 8 ox
{-# INLINE tsSwapIf #-}

-- Tri d'une partition (SPEC 4.8) : n tuples à l'adresse a. La plus petite part est triée par un appel, la plus
-- grande par l'appel terminal.
tsSort :: P -> Int -> IO ()
tsSort !a !n
  | n > 24 = do
      let m = a `plusPtr` (16 * (n `quot` 2))
          l = a `plusPtr` (16 * (n - 1))
      tsSwapIf m a
      tsSwapIf l a
      tsSwapIf l m
      pk <- ri m 0
      po <- ri m 8
      let up !i = do  -- avance tant que le tuple est avant le pivot
            k <- ri i 0
            o <- ri i 8
            if tsLess k o pk po then up (i `plusPtr` 16) else return i
          down !j = do  -- recule tant que le pivot est avant le tuple
            k <- ri j 0
            o <- ri j 8
            if tsLess pk po k o then down (j `plusPtr` (-16)) else return j
          split !i0 !j0 = do
            i <- up (i0 `plusPtr` 16)
            j <- down (j0 `plusPtr` (-16))
            if i >= j
              then return j
              else do
                ki <- ri i 0
                oi <- ri i 8
                ri j 0 >>= wi i 0
                ri j 8 >>= wi i 8
                wi j 0 ki
                wi j 8 oi
                split i j
      j <- split a l
      let left = (j `minusPtr` a) `quot` 16 + 1
      if left < n - left
        then tsSort a left >> tsSort (a `plusPtr` (16 * left)) (n - left)
        else tsSort (a `plusPtr` (16 * left)) (n - left) >> tsSort a left
  | otherwise = insert (a `plusPtr` 16)
  where
    end = a `plusPtr` (16 * n)
    insert !p
      | p >= end = return ()
      | otherwise = do
          xk <- ri p 0
          xo <- ri p 8
          let shift !q
                | q > a = do
                    k <- ri q (-16)
                    o <- ri q (-8)
                    if tsLess xk xo k o then wi q 0 k >> wi q 8 o >> shift (q `plusPtr` (-16)) else return q
                | otherwise = return q
          q <- shift p
          wi q 0 xk
          wi q 8 xo
          insert (p `plusPtr` 16)

tsOpen :: Env -> IO (IO ())
tsOpen env = do
  price <- colOpen env "orders" "o_totalprice"
  date <- colOpen env "orders" "o_orderdate"
  okey <- colOpen env "orders" "o_orderkey"
  pmin <- minimum <$> forM [0 .. cNblocks price - 1] (eMin price)  -- bornes du prix : cartes de zones
  pmax <- maximum <$> forM [0 .. cNblocks price - 1] (eMax price)
  bases <- structs (8 * nPart)  -- rang de départ de chaque partition
  outs <- structs (64 * maxT)   -- par fil, les adresses de trois tableaux par bloc de rangs : somme, dernière ligne
  let total = cNrows price
      nblocks = (total + tsRanks - 1) `quot` tsRanks
      -- partition : écart au prix maximal >> shift
      shift = length (takeWhile (\d -> (pmax - pmin) `shiftR` d >= nPart) [0 ..])
      nt = eNt env
      ctr = eCounter env
      scatterTask tid = do  -- tuples répartis par plages de prix
        let s = scratchOf env tid
            p = partsOf (eParts env) tid
        partsInit p (arenaOf env tid) 16
        forMorsels env $ \b -> do
          count <- eCount price b
          forVectors count $ \st n -> do
            unpack price b st n (sA s)
            unpack date b st n (sB s)
            unpack okey b st n (sC s)
            forN n $ \i -> do
              pr <- peekElemOff (sA s) i
              d <- peekElemOff (sB s) i
              o <- peekElemOff (sC s) i
              let gap = pmax - fromIntegral pr
              t <- partsPush p 16 (gap `unsafeShiftR` shift)
              wi t 0 (gap `unsafeShiftL` 16 .|. fromIntegral d)
              wi t 8 (fromIntegral o)
        partsClose p
      sortTask tid = do  -- une partition : recopiée, triée, puis parcourue avec le rang de chaque ligne
        let a = arenaOf env tid
            res = perThread outs tid
        sums <- arenaAlloc a (8 * nblocks)
        lkey <- arenaAlloc a (8 * nblocks)
        lokey <- arenaAlloc a (8 * nblocks)
        wp res 0 sums
        wp res 8 lkey
        wp res 16 lokey
        forN nblocks $ \b -> wi sums (8 * b) 0 >> wi lokey (8 * b) (-1)
        forMorsels env $ \k -> do
          n <- partsCount (eParts env) nt k
          when (n > 0) $ do
            tu <- arenaAlloc a (16 * n)
            _ <- partsFold (eParts env) nt k 16 0 noAhead $ \w t -> do
              ri t 0 >>= wi tu w
              ri t 8 >>= wi tu (w + 8)
              return (w + 16)
            tsSort tu n
            base <- ri bases (8 * k)  -- rang de la ligne qui précède la partition
            let walk !i !r
                  | i >= n = return ()
                  | otherwise = do
                      let r1 = r + 1
                          b = (r1 - 1) `quot` tsRanks
                      o <- ri tu (16 * i + 8)
                      x <- ri sums (8 * b)
                      wi sums (8 * b) (x + r1 * (o `rem` 1000))
                      when (r1 `rem` tsRanks == 0 || r1 == total) $ do
                        ri tu (16 * i) >>= wi lkey (8 * b)
                        wi lokey (8 * b) o
                      walk (i + 1) r1
            walk 0 base
  return $ do
    counterSet ctr (cNblocks price)
    run env scatterTask
    counts <- forM [0 .. nPart - 1] (partsCount (eParts env) nt)
    zipWithM_ (\k r -> wi bases (8 * k) r) [0 ..] (scanl (+) 0 counts)
    counterSet ctr nPart
    run env sortTask
    forM_ [0 .. nblocks - 1] $ \b -> do
      rows <- forM [0 .. nt - 1] $ \t -> do
        let res = perThread outs t
        sums <- rp res 0
        lkey <- rp res 8
        lokey <- rp res 16
        (,,) <$> ri sums (8 * b) <*> ri lkey (8 * b) <*> ri lokey (8 * b)
      let (key, ok) = last ((0, -1) : [(k, o) | (_, k, o) <- rows, o >= 0])
          fields = [min ((b + 1) * tsRanks) total, ok, pmax - key `shiftR` 16, key .&. 0xFFFF, sum [x | (x, _, _) <- rows]]
      out env (intercalate "|" (map show fields) ++ "\n")

-- ================================================================================================ C4
c4Open :: Env -> IO (IO ())
c4Open env = do
  uid <- colOpen env "hits" "UserID"
  counts <- structs (64 * maxT)  -- par fil : clés distinctes, puis présence de la valeur -1
  maps <- structs (64 * maxT)
  let nt = eNt env
      ctr = eCounter env
      scatterTask tid = do
        let s = scratchOf env tid
            p = partsOf (eParts env) tid
        partsInit p (arenaOf env tid) 8
        forMorsels env $ \b -> do
          count <- eCount uid b
          off <- eDataOff uid b
          let v = cData uid `plusPtr` off :: P  -- 64 bits : valeurs telles quelles
          forVectors count $ \st n -> do
            forN n (\i -> r64 v (8 * (st + i)) >>= pokeElemOff (sH s) i . hash64)
            forN n $ \i -> do
              h <- peekElemOff (sH s) i
              t <- partsPush p 8 (partOf h)
              r64 v (8 * (st + i)) >>= w64 t 0
        partsClose p
      countTask tid = do
        let a = arenaOf env tid
            m = perThread maps tid
            res = perThread counts tid
        wi res 0 0
        wi res 8 0
        forMorsels env $ \k -> do
          n <- partsCount (eParts env) nt k
          mapInit m a (pow2Start n)
          partsEachAhead (eParts env) nt k 8 (\far -> ri far 0 >>= prefetchCell m) $ \t -> do
            key <- ri t 0
            -- la valeur qui marque les cases vides est comptée à part
            if key == -1 then wi res 8 1 else void (mapUpsert m key)
          ri m 16 >>= addTo res
  return $ do
    counterSet ctr (cNblocks uid)
    run env scatterTask
    counterSet ctr nPart
    run env countTask
    count <- sum <$> forM [0 .. nt - 1] (\t -> ri (perThread counts t) 0)
    minus1 <- maximum <$> forM [0 .. nt - 1] (\t -> ri (perThread counts t) 8)
    out env (show (count + minus1) ++ "\n")

-- ================================================================================================ agrégations par chaîne
-- C12, C16, C33, C36 : les lignes retenues sont hachées, réparties, puis agrégées partition par partition ; chaque
-- fil garde ses dix premiers groupes. Tuple de 32 octets : hachage, entier, position, longueur (32 bits).
csOpen :: Int -> Env -> IO (IO ())
csOpen mode env = do
  str <- colOpen env "hits" (if mode == 12 || mode == 16 then "SearchPhrase" else "URL")
  uidCol <- if mode == 16 then colOpen env "hits" "UserID" else return str
  counter <- if mode == 36 then colOpen env "hits" "CounterID" else return str
  date <- if mode == 36 then colOpen env "hits" "EventDate" else return str
  dch <- if mode == 36 then colOpen env "hits" "DontCountHits" else return str
  refresh <- if mode == 36 then colOpen env "hits" "IsRefresh" else return str
  tops <- structs (topSize * maxT)
  maps <- structs (64 * maxT)
  let lo = daysFromCivil 2013 7 1
      hi = daysFromCivil 2013 7 31
      nt = eNt env
      ctr = eCounter env
      bytes = cAux str
      scatterTask tid = do
        let s = scratchOf env tid
            p = partsOf (eParts env) tid
        partsInit p (arenaOf env tid) 32
        forMorsels env $ \b -> do
          count <- eCount str b
          -- cartes de zones : compteur et date
          skip <-
            if mode /= 36
              then return False
              else do
                cmin <- eMin counter b
                cmax <- eMax counter b
                dmin <- eMin date b
                dmax <- eMax date b
                return (cmin > 62 || cmax < 62 || dmax < lo || dmin > hi)
          unless skip $ do
            uid <- if mode == 16 then (\off -> cData uidCol `plusPtr` off) <$> eDataOff uidCol b else return nullPtr
            pos0 <- eAuxOff str b
            let vectors !st !pos
                  | st >= count = return ()
                  | otherwise = do
                      let n = min (count - st) vec
                      unpack str b st n (sA s)  -- longueurs
                      let prefix !i !q
                            | i >= n = return q
                            | otherwise = do
                                pokeElemOff (sX s) i (fromIntegral q)
                                l <- peekElemOff (sA s) i
                                prefix (i + 1) (q + fromIntegral l)
                      pos' <- prefix 0 pos
                      k <-
                        if mode == 36
                          then do
                            unpack counter b st n (sB s)
                            k1' <- selBetween (sB s) n 62 62 st (sPos s)
                            if k1' == 0
                              then return 0
                              else do
                                unpackSel date b (sPos s) k1' (sC s) (sTmp s)
                                unpackSel dch b (sPos s) k1' (sD s) (sTmp s)
                                unpackSel refresh b (sPos s) k1' (sE s) (sTmp s)
                                let keep !i !k2'
                                      | i >= k1' = return k2'
                                      | otherwise = do
                                          j <- subtract st . fromIntegral <$> peekElemOff (sPos s) i
                                          dt <- peekElemOff (sC s) i
                                          d <- peekElemOff (sD s) i
                                          e <- peekElemOff (sE s) i
                                          l <- peekElemOff (sA s) j
                                          pokeElemOff (sSel s) k2' (fromIntegral j)
                                          keep (i + 1) (k2' + (between dt (fromIntegral lo) (fromIntegral hi) .&. between d 0 0 .&. between e 0 0 .&. between l 1 maxBound))
                                keep 0 0
                          else
                            if mode == 12
                              then selBetween (sA s) n 1 maxBound 0 (sSel s)
                              else forN n (\i -> pokeElemOff (sSel s) i (fromIntegral i)) >> return n
                      forN k $ \j -> do
                        i <- fromIntegral <$> peekElemOff (sSel s) j
                        q <- peekElemOff (sX s) i
                        l <- peekElemOff (sA s) i
                        hashBytesTo (bytes `plusPtr` fromIntegral q) (fromIntegral l) (sH s) j
                      when (uid /= nullPtr) $
                        forN k $ \j -> do
                          i <- fromIntegral <$> peekElemOff (sSel s) j
                          u <- r64 uid (8 * (st + i))
                          h <- peekElemOff (sH s) j
                          let g = hash64 (h `xor` (u * k2))
                          pokeElemOff (sH s) j (if g == 0 then 1 else g)
                      forN k $ \j -> do
                        i <- fromIntegral <$> peekElemOff (sSel s) j
                        h <- peekElemOff (sH s) j
                        t <- partsPush p 32 (partOf h)
                        w64 t 0 h
                        if uid /= nullPtr then r64 uid (8 * (st + i)) >>= w64 t 8 else w64 t 8 0
                        peekElemOff (sX s) i >>= pokeByteOff t 16
                        peekElemOff (sA s) i >>= pokeByteOff t 24
                      vectors (st + vec) pos'
            vectors 0 pos0
        partsClose p
      aggTask tid = do
        let a = arenaOf env tid
            m = perThread maps tid
            top = tops `plusPtr` (topSize * tid)
        wi top 320 0
        forMorsels env $ \k -> do
          n <- partsCount (eParts env) nt k
          smapInit m a (pow2Start n) bytes
          -- à aheadTuples tuples : la case et les octets du tuple ; à mi-distance : les octets de la case
          let ahead far = do
                cells <- rp m 0
                mask <- ri m 8
                hf <- r64 far 0
                prefetch (cells `plusPtr` (32 * slot hf mask))
                ri far 16 >>= \ref -> prefetch (bytes `plusPtr` ref)
                hm <- r64 far (-32 * (aheadTuples `div` 2))
                let c = cells `plusPtr` (32 * slot hm mask)
                hc <- r64 c 0
                when (hc == hm) (ri c 16 >>= \ref -> prefetch (bytes `plusPtr` ref))
          partsEachAhead (eParts env) nt k 32 ahead $ \t -> do
            h <- r64 t 0
            ik <- ri t 8
            r <- ri t 16
            l <- r32 t 24
            smapAdd m h ik r l
          cells <- rp m 0
          mask <- ri m 8
          forN (mask + 1) $ \j -> do
            let c = cells `plusPtr` (32 * j)
            h <- r64 c 0
            when (h /= 0) $ do
              cnt <- r32 c 28
              l <- r32 c 24
              ik <- ri c 8
              r <- ri c 16
              topAdd bytes top cnt l ik r
  return $ do
    counterSet ctr (cNblocks str)
    run env scatterTask
    counterSet ctr nPart
    run env aggTask
    best <- structs topSize
    forM_ [0 .. nt - 1] $ \t -> do
      let top = tops `plusPtr` (topSize * t)
      n <- ri top 320
      forN n $ \i -> do
        let e = top `plusPtr` (32 * i)
        cnt <- r32 e 0
        l <- r32 e 4
        ik <- ri e 8
        r <- ri e 16
        topAdd bytes best cnt l ik r
    n <- ri best 320
    forN n $ \i -> do
      let e = best `plusPtr` (32 * i)
      cnt <- r32 e 0
      l <- r32 e 4
      ik <- ri e 8
      r <- ri e 16
      when (mode == 16) (out env (show ik ++ "|"))
      outBytes env (bytes `plusPtr` r) l
      out env ("|" ++ show cnt ++ "\n")

-- ================================================================================================ C20
c20Open :: Env -> IO (IO ())
c20Open env = do
  url <- colOpen env "hits" "URL"
  counts <- structs (64 * maxT)
  let google = Ptr "google"# :: P
      task tid = do
        let s = scratchOf env tid
            res = perThread counts tid
        wi res 0 0
        forMorsels env $ \b -> do
          nbytes <- blockLengths url b (sLen s)
          off <- eAuxOff url b
          searchBlock (cAux url `plusPtr` off) nbytes (sLen s) google 6 (sRows s) >>= addTo res
  return $ do
    counterSet (eCounter env) (cNblocks url)
    run env task
    count <- sum <$> forM [0 .. eNt env - 1] (\t -> ri (perThread counts t) 0)
    out env (show count ++ "\n")

-- ================================================================================================ VK
-- Les dix plus proches voisins de chaque vecteur de requête, en distance euclidienne au carré, par parcours exhaustif
-- de la base, tranche de vkTile vecteurs par tranche ; distance = norme de la requête + norme du vecteur - 2 x produit.
-- Chaque fil garde, par requête, ses dix meilleurs dans un tableau trié par (distance, identifiant) : dix couples de
-- 8 octets, un flottant puis un entier de 32 bits. Au niveau portable, chaque requête fait son produit scalaire avec
-- chaque vecteur de la tranche. Au niveau spécialisé, la tranche est transposée (SPEC, 4.9), et vkFront requêtes à la
-- fois reçoivent leurs distances à tous ses vecteurs.

-- Le couple (d, ident) précède-t-il le couple de rang j du tableau b ?
nearBefore :: Float -> Int32 -> P -> Int -> IO Bool
nearBefore d ident b j = do
  xd <- peekByteOff b (8 * j) :: IO Float
  if d < xd then return True
    else if d > xd then return False
    else (ident <) <$> (peekByteOff b (8 * j + 4) :: IO Int32)
{-# INLINE nearBefore #-}

-- Insère (d, ident) à sa place parmi les dix couples de b.
nearInsert :: P -> Float -> Int32 -> IO ()
nearInsert b d ident = go (vkK - 1)
  where
    go !j = do
      up <- if j > 0 then nearBefore d ident b (j - 1) else return False
      if up
        then r64 b (8 * (j - 1)) >>= w64 b (8 * j) >> go (j - 1)
        else pokeByteOff b (8 * j) d >> pokeByteOff b (8 * j + 4) ident

nearClear :: P -> Int -> IO ()
nearClear b n = forN n (\i -> pokeByteOff b (8 * i) (1 / 0 :: Float) >> pokeByteOff b (8 * i + 4) (maxBound :: Int32))

vkOpen :: Env -> IO (IO ())
vkOpen env = do
  base <- colOpen env "base" "vec"
  query <- colOpen env "query" "vec"
  when (cKind base /= 3 || cKind query /= 3 || cAuxCount base /= vkDim || cAuxCount query /= vkDim) (dieWith "vecteurs")
  let nq = cNrows query
      nb = cNrows base
      nt = eNt env
      bv = castPtr (cData base) :: Ptr Float  -- les vecteurs sont lus en place
      qv = castPtr (cData query) :: Ptr Float
      vector :: Ptr Float -> Int -> Ptr Float
      vector p i = p `plusPtr` (4 * vkDim * i)
  qn <- castPtr <$> hugeAlloc (4 * nq) :: IO (Ptr Float)
  best <- hugeAlloc (8 * vkK * (nq * nt + 1))  -- les dix de la fusion suivent ceux des fils
  let -- Niveau portable : les normes d'un morceau, puis chaque requête devant chaque tranche.
      direct tid mine = do
        norm <- castPtr <$> arenaAlloc (arenaOf env tid) (4 * vec) :: IO (Ptr Float)
        forMorsels env $ \m -> do
          let row = m * vec
              n = min (nb - row) vec
              v = vector bv row
          forN n (\i -> let a = vector v i in pokeElemOff norm i (dot a a))
          let tiles !t
                | t >= n = return ()
                | otherwise = do  -- tranche de vecteurs qui tient dans le cache de premier niveau
                    let te = min (t + vkTile) n
                    forN nq $ \q -> do
                      xn <- peekElemOff qn q
                      let x = vector qv q
                          b = mine `plusPtr` (8 * vkK * q) :: P
                          go !i
                            | i >= te = return ()
                            | otherwise = do
                                ni <- peekElemOff norm i
                                let d = xn + ni - 2 * dot x (vector v i)
                                    ident = fromIntegral (row + i) :: Int32
                                before <- nearBefore d ident b (vkK - 1)
                                when before (nearInsert b d ident)
                                go (i + 1)
                      go t
                    tiles (t + vkTile)
          tiles 0
      -- Niveau spécialisé : par tranche, ses normes, sa transposition, puis les requêtes, vkFront à la fois.
      transposed tid mine = do
        norm <- castPtr <$> arenaAlloc (arenaOf env tid) (4 * vkTile) :: IO (Ptr Float)
        tile <- castPtr <$> arenaAlloc (arenaOf env tid) (4 * vkDim * vkTile) :: IO (Ptr Float)  -- la tranche : 32 Kio
        dist <- castPtr <$> arenaAlloc (arenaOf env tid) (4 * vkFront * vkTile) :: IO (Ptr Float)
        -- Les distances d'une requête aux tn vecteurs d'une tranche, dont le premier a l'identifiant ident0, devant ses
        -- dix meilleurs. Si aucune n'atteint celle du dixième, rien à faire ; sinon elles sont présentées dans l'ordre
        -- des identifiants, comme si les vecteurs étaient venus un par un.
        let offer :: Ptr Float -> Int -> Int32 -> P -> IO ()
            offer d tn ident0 b = do
              w <- peekByteOff b (8 * (vkK - 1)) :: IO Float
              close <- vkClose d w
              when close $ forN tn $ \i -> do
                x <- peekElemOff d i
                let ident = ident0 + fromIntegral i
                before <- nearBefore x ident b (vkK - 1)
                when before (nearInsert b x ident)
        forMorsels env $ \m -> do
          let row = m * vec
              n = min (nb - row) vec
              tiles !t
                | t >= n = return ()
                | otherwise = do  -- tranche de vecteurs qui tient dans le cache de premier niveau
                    let tn = min vkTile (n - t)
                        v = vector bv (row + t)
                        ident0 = fromIntegral (row + t) :: Int32
                    -- normes : chaque vecteur avec lui-même ; une tranche incomplète : celles des zéros
                    forN vkTile (\i -> pokeElemOff norm i (if i < tn then let a = vector v i in dot a a else 0))
                    vkTranspose v tn tile
                    let fronts !q
                          | q + vkFront <= nq = do
                              vkMany tile (vector qv q) norm (qn `plusPtr` (4 * q)) dist
                              forN vkFront $ \z ->
                                offer (dist `plusPtr` (4 * vkTile * z)) tn ident0 (mine `plusPtr` (8 * vkK * (q + z)))
                              fronts (q + vkFront)
                          | q < nq = do
                              vkOne tile (vector qv q) norm (qn `plusPtr` (4 * q)) dist
                              offer dist tn ident0 (mine `plusPtr` (8 * vkK * q))
                              fronts (q + 1)
                          | otherwise = return ()
                    fronts 0
                    tiles (t + vkTile)
          tiles 0
      task tid = do
        let mine = best `plusPtr` (8 * vkK * nq * tid) :: P
        nearClear mine (nq * vkK)
        if special then transposed tid mine else direct tid mine
  return $ do
    forN nq (\q -> let x = vector qv q in pokeElemOff qn q (dot x x))
    counterSet (eCounter env) ((nb + vec - 1) `quot` vec)
    run env task
    let top = best `plusPtr` (8 * vkK * nq * nt) :: P
    forN nq $ \q -> do  -- fusion des dix meilleurs de chaque fil
      nearClear top vkK
      forN nt $ \t -> forN vkK $ \j -> do
        let o = 8 * (vkK * (nq * t + q) + j)
        d <- peekByteOff best o :: IO Float
        ident <- peekByteOff best (o + 4) :: IO Int32
        before <- nearBefore d ident top (vkK - 1)
        when before (nearInsert top d ident)
      forN vkK $ \j -> do
        d <- peekByteOff top (8 * j) :: IO Float
        ident <- peekByteOff top (8 * j + 4) :: IO Int32
        when (ident /= maxBound) $
          out env (show q ++ "|" ++ show (j + 1) ++ "|" ++ show ident ++ "|" ++ show (truncate d :: Int) ++ "\n")

-- ================================================================================================ principal
main :: IO ()
main = do
  args <- getArgs
  when (length args < 4) (dieWith "usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]")
  let query = args !! 0
      nt = read (args !! 1) :: Int
      reps = read (args !! 2) :: Int
      printResult = length args > 4 && args !! 4 == "--print"
  when (nt < 1 || nt > maxT) (dieWith "nombre de fils")
  setNumCapabilities nt
  -- le fil principal du programme est lié à un fil du système : le travail part dans un fil léger épinglé
  finished <- newEmptyMVar
  _ <- forkOn 0 $ do
    arenas <- structs (64 * maxT)
    scratch <- hugeAlloc (scratchSize * nt)
    parts <- hugeAlloc (partsSize * nt)
    parts2 <- hugeAlloc (partsSize * nt)
    years <- structs (4 * 200)
    forN 200 (\y -> pokeElemOff (castPtr years :: Ptr Int32) y (fromIntegral (daysFromCivil (1970 + y) 1 1)))
    counter <- newCounter
    pool <- poolStart nt
    res <- newIORef []
    let env = Env { eNt = nt, eData = args !! 3, eArenas = arenas, eScratch = scratch, eParts = parts, eParts2 = parts2
                  , eCounter = counter, eYears = castPtr years, ePool = pool, eRes = res }
    runQuery <- case query of
      "t1" -> t1Open env
      "t6" -> t6Open env
      "t9" -> t9Open env
      "t18" -> t18Open env
      "ts" -> tsOpen env
      "c4" -> c4Open env
      "c12" -> csOpen 12 env
      "c16" -> csOpen 16 env
      "c33" -> csOpen 33 env
      "c36" -> csOpen 36 env
      "c20" -> c20Open env
      "vk" -> vkOpen env
      _ -> dieWith "requête inconnue"
    forM_ [0 .. reps - 1] $ \r -> do
      forM_ [0 .. nt - 1] (arenaReset . arenaOf env)
      writeIORef res []
      t0 <- getMonotonicTimeNSec
      runQuery
      t1 <- getMonotonicTimeNSec
      text <- B.concat . reverse <$> readIORef res
      printf "RESULT;%s;%s;%d;%d;%.6f;%016x\n" query levelName nt r (fromIntegral (t1 - t0) * 1e-9 :: Double) (fnv1a text)
      when (printResult && r == reps - 1) (B.putStr text)
      hFlush stdout
    putMVar finished ()
  takeMVar finished
