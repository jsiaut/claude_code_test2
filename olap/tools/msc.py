"""Format binaire commun des colonnes de la v7 (docs/V7.md, 5 et 29 ; olap/SPEC.md, 2) : écrivain et relecteur.

Un fichier par colonne, petit-boutiste, en blocs de BLOCK lignes décodables séparément :

  en-tête, 64 octets :
     0  char[4]  « MSC2 »
     4  u32      genre : 0 entiers, 1 chaînes en dictionnaire, 2 chaînes en clair, 3 vecteurs de flottants
     8  u32      type décodé : 0 les valeurs tiennent sur 32 bits signés, 1 sur 64 bits, 2 flottants de 32 bits
    12  u32      lignes par bloc (65 536)
    16  u64      nombre de lignes
    24  u64      nombre de blocs
    32  u64      position du répertoire des blocs
    40  u64      position de la zone des valeurs
    48  u64      position de la zone annexe (genre 1 : dictionnaire ; genre 2 : octets des chaînes)
    56  u64      genre 1 : nombre d'entrées du dictionnaire ; genre 2 : nombre d'octets des chaînes ; genre 3 :
                 dimension des vecteurs
  répertoire, 48 octets par bloc :
     i64 minimum, i64 maximum, u64 position des données du bloc dans la zone des valeurs, u64 position des octets du
     bloc dans la zone annexe (genre 2 ; sinon 0), u32 largeur en bits, u32 nombre de lignes du bloc, u32 encodage,
     u32 paramètre de l'encodage
  zone des valeurs : les données de chaque bloc, à la suite, par mots de 64 bits ; elle est suivie de 8 octets nuls.
  genre 1 : les valeurs sont les codes ; zone annexe : u32 positions[entrées + 1], puis les octets des entrées, triées.
  genre 2 : les valeurs sont les longueurs ; zone annexe : les octets des chaînes dans l'ordre des lignes, suivis de
     8 octets nuls.
  genre 3 : la zone des valeurs commence à un multiple de 64 octets et porte les vecteurs, à la suite, en clair.

Un bloc d'entiers, de codes ou de longueurs prend le plus petit de quatre encodages (à égalité, le premier) :

  0  autour du minimum : les valeurs moins le minimum du bloc, sur « largeur » bits chacune (0 à 32), mises bout à bout
     bit de poids faible d'abord ; un groupe de 64 valeurs occupe « largeur » mots, le dernier groupe est complété par
     des zéros. Largeur 64 (type 1) : les valeurs telles quelles.
  1  dictionnaire : i32 valeurs[paramètre], les valeurs distinctes du bloc, triées, complétées à un mot ; puis le rang
     de chaque valeur dans ce dictionnaire, compacté comme en 0 sur « largeur » bits.
  2  plages : u32 jalons[32], i32 valeur[paramètre], u32 fin[paramètre], complétés à un mot. La plage r couvre les
     lignes de fin[r - 1] (0 pour la première) à fin[r] exclue ; jalons[j] est la plage de la ligne 2048 j.
  3  deltas : i32 premiers[32], i32 plus petit écart, 4 octets nuls ; puis, compacté comme en 0 sur « largeur » bits,
     l'écart de chaque ligne à la précédente moins le plus petit écart. premiers[j] est la valeur de la ligne 2048 j,
     dont l'écart n'est pas lu (il est écrit nul).

Le minimum et le maximum d'un bloc (des valeurs, des codes ou des longueurs) servent de carte de zones."""
import os, struct
import numpy as np

BLOCK = 65536
STEP = 2048  # lignes entre deux jalons : le vecteur des moteurs
MAGIC = b"MSC2"
INT, DICT, STR, VEC = 0, 1, 2, 3
E_FOR, E_DICT, E_RLE, E_DELTA = 0, 1, 2, 3
HEADER = struct.Struct("<4sIIIQQQQQQ")
ENTRY = struct.Struct("<qqQQIIII")


def width_of(span):
    """Largeur d'un bloc dont les valeurs moins le minimum vont de 0 à span : 0 à 32 bits, sinon 64."""
    w = int(span).bit_length()
    return w if w <= 32 else 64


def pack(vals, width):
    """Compacte des valeurs non signées (np.uint64, < 2**width) : mots de 64 bits, groupes de 64 valeurs."""
    n = len(vals)
    if width == 0:
        return np.zeros(0, np.uint64)
    if width == 64:
        return np.ascontiguousarray(vals, np.uint64)
    groups = (n + 63) // 64
    g = np.zeros(groups * 64, np.uint64)
    g[:n] = vals
    g = g.reshape(groups, 64)
    words = np.zeros((groups, width), np.uint64)  # 64 valeurs de « width » bits font « width » mots
    for j in range(64):
        bit = j * width
        idx, sh = bit >> 6, bit & 63
        words[:, idx] |= g[:, j] << np.uint64(sh)
        if sh + width > 64:
            words[:, idx + 1] |= g[:, j] >> np.uint64(64 - sh)
    return words.reshape(-1)


def unpack(words, width, n):
    """Inverse de pack : n valeurs (np.uint64)."""
    if width == 0:
        return np.zeros(n, np.uint64)
    if width == 64:
        return np.array(words[:n], np.uint64)
    groups = (n + 63) // 64
    w = np.asarray(words[:groups * width], np.uint64).reshape(groups, width)
    out = np.zeros((groups, 64), np.uint64)
    mask = np.uint64((1 << width) - 1)
    for j in range(64):
        bit = j * width
        idx, sh = bit >> 6, bit & 63
        v = w[:, idx] >> np.uint64(sh)
        if sh + width > 64:
            v = v | (w[:, idx + 1] << np.uint64(64 - sh))
        out[:, j] = v & mask
    return out.reshape(-1)[:n]


def _words(raw):
    """Octets complétés à un nombre entier de mots de 64 bits."""
    return raw + b"\0" * (-len(raw) % 8)


def encode(b):
    """Le plus petit encodage d'un bloc (np.int64) : (encodage, paramètre, largeur, octets), et si le bloc est large."""
    n = len(b)
    lo, hi = int(b.min()), int(b.max())
    w = width_of(hi - lo)
    if w == 64 or not (-2**31 <= lo and hi < 2**31):
        return (E_FOR, 0, w, pack(b.astype(np.uint64) if w == 64 else (b - lo).astype(np.uint64), w).tobytes()), True
    cands = [(E_FOR, 0, w, pack((b - lo).astype(np.uint64), w).tobytes())]
    # dictionnaire
    d, codes = np.unique(b, return_inverse=True)
    wd = int(len(d) - 1).bit_length()
    cands.append((E_DICT, len(d), wd, _words(d.astype("<i4").tobytes()) + pack(codes.astype(np.uint64), wd).tobytes()))
    # plages
    ends = np.append(np.flatnonzero(np.diff(b) != 0) + 1, n)
    marks = np.searchsorted(ends, np.arange(BLOCK // STEP) * STEP, side="right")
    cands.append((E_RLE, len(ends), w, _words(marks.astype("<u4").tobytes() + b[ends - 1].astype("<i4").tobytes()
                                               + ends.astype("<u4").tobytes())))
    # deltas : l'écart des lignes multiples de STEP n'est pas lu
    dl = np.zeros(n, np.int64)
    dl[1:] = np.diff(b)
    read = np.ones(n, bool)
    read[::STEP] = False
    dmin = int(dl[read].min()) if read.any() else 0
    st = np.where(read, dl - dmin, 0)
    wl = width_of(int(st.max()))
    if wl <= 32 and -2**31 <= dmin < 2**31:
        first = np.zeros(BLOCK // STEP, np.int64)
        first[:(n + STEP - 1) // STEP] = b[::STEP]
        cands.append((E_DELTA, 0, wl, first.astype("<i4").tobytes() + struct.pack("<iI", dmin, 0)
                      + pack(st.astype(np.uint64), wl).tobytes()))
    return min(cands, key=lambda c: (len(c[3]), c[0])), False


class Writer:
    """Écrit une colonne au fil de l'eau : append() autant de fois qu'il faut, puis close()."""

    def __init__(self, path, kind, dictionary=None):
        self.path, self.kind = path, kind
        self.data = open(path + ".data", "wb")
        self.aux = open(path + ".aux", "wb") if kind == STR else None
        self.entries, self.nrows, self.data_off, self.aux_off = [], 0, 0, 0
        self.pending = np.zeros(0, np.int64)       # valeurs en attente d'un bloc complet
        self.pending_bytes = []                   # genre 2 : octets en attente, dans l'ordre
        self.wide = False
        self.dictionary = dictionary              # genre 1 : liste triée d'octets

    def append(self, values, data=None):
        """values : entiers (genre 0), codes (genre 1) ou longueurs (genre 2) ; data : octets des chaînes (genre 2)."""
        v = np.concatenate([self.pending, np.asarray(values, np.int64)])
        if self.kind == STR:
            self.pending_bytes.append(bytes(data))
        full = len(v) // BLOCK * BLOCK
        self._blocks(v[:full])
        self.pending = v[full:]

    def _blocks(self, v):
        if self.kind == STR and len(v):
            buf = b"".join(self.pending_bytes)
            used = int(v.sum())
            self.aux.write(buf[:used])
            self.pending_bytes = [buf[used:]]
        for a in range(0, len(v), BLOCK):
            self._block(v[a:a + BLOCK])

    def _block(self, b):
        (enc, par, w, raw), wide = encode(b)
        self.wide |= wide
        self.data.write(raw)
        self.entries.append((int(b.min()), int(b.max()), self.data_off, self.aux_off, w, len(b), enc, par))
        self.data_off += len(raw)
        self.nrows += len(b)
        if self.kind == STR:
            self.aux_off += int(b.sum())

    def close(self):
        if len(self.pending):
            last = self.pending
            self.pending = np.zeros(0, np.int64)
            if self.kind == STR:
                buf = b"".join(self.pending_bytes)
                assert len(buf) == int(last.sum()), (len(buf), int(last.sum()))
                self.aux.write(buf)
                self.pending_bytes = []
            self._block(last)
        self.data.close()
        aux_count = 0
        if self.kind == STR:
            self.aux.close()
            aux_count = self.aux_off
        off_dir = HEADER.size
        off_data = off_dir + ENTRY.size * len(self.entries)
        off_aux = off_data + self.data_off + 8
        with open(self.path, "wb") as f:
            if self.kind == DICT:
                aux_count = len(self.dictionary)
            f.write(HEADER.pack(MAGIC, self.kind, int(self.wide), BLOCK, self.nrows, len(self.entries), off_dir, off_data,
                                off_aux, aux_count))
            for e in self.entries:
                f.write(ENTRY.pack(*e))
            with open(self.path + ".data", "rb") as d:
                while chunk := d.read(1 << 24):
                    f.write(chunk)
            f.write(b"\0" * 8)
            if self.kind == DICT:
                pos = np.zeros(len(self.dictionary) + 1, np.uint32)
                pos[1:] = np.cumsum([len(x) for x in self.dictionary])
                f.write(pos.tobytes())
                f.write(b"".join(self.dictionary))
                f.write(b"\0" * 8)
            elif self.kind == STR:
                with open(self.path + ".aux", "rb") as d:
                    while chunk := d.read(1 << 24):
                        f.write(chunk)
                f.write(b"\0" * 8)
                os.remove(self.path + ".aux")
        os.remove(self.path + ".data")
        return self.nrows


def write_vectors(path, m):
    """Écrit une colonne de vecteurs (genre 3) : matrice (lignes, dimension) de flottants de 32 bits ; rend ses lignes."""
    m = np.ascontiguousarray(m, "<f4")
    n, dim = m.shape
    nblocks = (n + BLOCK - 1) // BLOCK
    off_dir = HEADER.size
    off_data = (off_dir + ENTRY.size * nblocks + 63) // 64 * 64
    with open(path, "wb") as f:
        f.write(HEADER.pack(MAGIC, VEC, 2, BLOCK, n, nblocks, off_dir, off_data, off_data + 4 * n * dim + 8, dim))
        for b in range(nblocks):
            f.write(ENTRY.pack(0, 0, 4 * dim * b * BLOCK, 0, 32, min(BLOCK, n - b * BLOCK), E_FOR, 0))
        f.write(b"\0" * (off_data - f.tell()))
        f.write(m.tobytes())
        f.write(b"\0" * 8)
    return n


class Reader:
    """Relecteur d'une colonne (contrôles et essais ; les implémentations du banc ont le leur)."""

    def __init__(self, path):
        self.m = np.memmap(path, dtype=np.uint8, mode="r")
        (magic, self.kind, self.vtype, self.block, self.nrows, self.nblocks, self.off_dir, self.off_data, self.off_aux,
         self.aux_count) = HEADER.unpack(self.m[:HEADER.size].tobytes())
        assert magic == MAGIC and self.block == BLOCK
        raw = self.m[self.off_dir:self.off_dir + ENTRY.size * self.nblocks].tobytes()
        self.entries = [ENTRY.unpack_from(raw, i * ENTRY.size) for i in range(self.nblocks)]

    def _bits(self, pos, w, n):
        """n valeurs de w bits compactées à partir de l'octet pos de la zone des valeurs (np.int64)."""
        nwords = n if w == 64 else (n + 63) // 64 * w
        return unpack(np.frombuffer(self.m[pos:pos + 8 * nwords].tobytes(), np.uint64), w, n).astype(np.int64)

    def _ints(self, pos, n, dtype):
        return np.frombuffer(self.m[pos:pos + 4 * n].tobytes(), dtype).astype(np.int64)

    def block_values(self, b):
        """Valeurs décodées du bloc b (entiers, codes ou longueurs) : np.int64."""
        lo, hi, off, aux, w, n, enc, par = self.entries[b]
        pos = self.off_data + off
        if enc == E_FOR:
            v = self._bits(pos, w, n)
            return v if w == 64 else v + lo
        if enc == E_DICT:
            return self._ints(pos, par, "<i4")[self._bits(pos + (4 * par + 7) // 8 * 8, w, n)]
        if enc == E_RLE:
            k = BLOCK // STEP
            val, end = self._ints(pos + 4 * k, par, "<i4"), self._ints(pos + 4 * k + 4 * par, par, "<u4")
            v = np.repeat(val, np.diff(end, prepend=0))
            marks = self._ints(pos, k, "<u4")  # contrôle des jalons : la plage de chaque ligne multiple de STEP
            rows = np.arange(0, n, STEP)
            assert np.array_equal(marks[:len(rows)], np.searchsorted(end, rows, side="right")), "jalons de plages"
            return v
        assert enc == E_DELTA
        k = BLOCK // STEP
        first = self._ints(pos, k, "<i4")
        dmin = int(self._ints(pos + 4 * k, 1, "<i4")[0])
        v = self._bits(pos + 4 * k + 8, w, n) + dmin
        v[::STEP] = first[:(n + STEP - 1) // STEP]
        for a in range(0, n, STEP):  # somme préfixe par vecteur, à partir de son jalon
            v[a:a + STEP] = np.cumsum(v[a:a + STEP])
        return v

    def vectors(self):
        """Genre 3 : les vecteurs, en une matrice (lignes, dimension) de flottants de 32 bits."""
        assert self.kind == VEC and self.off_data % 64 == 0
        return np.frombuffer(self.m[self.off_data:self.off_data + 4 * self.nrows * self.aux_count], "<f4").reshape(
            self.nrows, self.aux_count)

    def values(self):
        return np.concatenate([self.block_values(b) for b in range(self.nblocks)]) if self.nblocks else np.zeros(0, np.int64)

    def dictionary(self):
        assert self.kind == DICT
        pos = np.frombuffer(self.m[self.off_aux:self.off_aux + 4 * (self.aux_count + 1)].tobytes(), np.uint32)
        base = self.off_aux + 4 * (self.aux_count + 1)
        return [self.m[base + int(pos[i]):base + int(pos[i + 1])].tobytes() for i in range(self.aux_count)]

    def block_strings(self, b):
        """Chaînes du bloc b (genre 2) : liste d'octets."""
        assert self.kind == STR
        lens = self.block_values(b)
        base = self.off_aux + self.entries[b][3]
        ends = np.cumsum(lens)
        buf = self.m[base:base + int(ends[-1])].tobytes() if len(ends) else b""
        return [buf[int(e - l):int(e)] for l, e in zip(lens, ends)]
