! v7 (docs/V7.md ; olap/SPEC.md) : le banc OLAP en Fortran (gfortran 16 : Fortran 2018, préprocesseur, OpenMP).
! Niveau portable seulement : le langage n'a ni types vectoriels, ni intrinsèques, ni préchargement (CHECKLIST.md).
!
! Usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]
!   requêtes : t1 t6 t9 t18 ts (données de TPC-H) c4 c12 c16 c20 c33 c36 (ClickBench) vk (SIFT1M)
!   sortie   : une ligne « RESULT;requête;niveau;fils;répétition;secondes;empreinte » par répétition ; l'empreinte est
!              le FNV-1a 64 bits du résultat canonique, que --print écrit aussi.
!
! Le langage n'a pas d'entiers non signés : les hachages sont calculés sur des entiers de 64 bits signés, avec des
! multiplications qui débordent (-fwrapv) et des décalages logiques (shiftr). La mémoire brute (colonnes chargées,
! arènes) est vue par des pointeurs Fortran posés sur des adresses (c_f_pointer).
module olap_m
  use, intrinsic :: iso_c_binding
  use, intrinsic :: iso_fortran_env, only: int32, int64, real32, error_unit, output_unit
  use omp_lib, only: omp_get_thread_num
  implicit none
  private
  public :: main

  integer(int32), parameter :: PBITS = 10        ! bits de partition
  integer(int32), parameter :: VEC = 2048        ! lignes d'un vecteur
  integer(int32), parameter :: BLOCK = 65536     ! lignes d'un bloc : un morceau
  integer(int32), parameter :: STEP = 2048       ! lignes entre deux jalons du format ; VEC en est un multiple
  integer(int32), parameter :: ENC_FOR = 0, ENC_DICT = 1, ENC_RLE = 2  ! autour du minimum, dictionnaire, plages ; 3 : deltas
  integer(int32), parameter :: VK_DIM = 128, VK_K = 10, VK_TILE = 64   ! VK : composantes, voisins gardés, tranche
  integer(int32), parameter :: VK_FRONT = 2                             ! VK : requêtes menées de front devant une tranche
  integer(int32), parameter :: NPART = 2**PBITS  ! partitions des grandes tables
  integer(int32), parameter :: MAXT = 64         ! fils au plus
  integer(int64), parameter :: CHUNK = 16384     ! octets utiles d'un morceau de tampon de partition
  integer(int64), parameter :: ARENA_BLOCK = 32 * 2_int64**20, HUGE_PAGE = 2_int64**21
  integer(int64), parameter :: HK1 = int(z'9E3779B97F4A7C15', int64), HK2 = int(z'C2B2AE3D27D4EB4F', int64)
  integer(int64), parameter :: ONES = int(z'0101010101010101', int64), HIGHS = int(z'8080808080808080', int64)
  integer(int32), parameter :: INT32_MIN = -huge(0_int32) - 1, INT32_MAX = huge(0_int32)

  interface
    function posix_memalign(p, align, n) bind(C, name='posix_memalign') result(rc)
      import :: c_ptr, c_size_t, c_int
      type(c_ptr), intent(out) :: p
      integer(c_size_t), value :: align, n
      integer(c_int) :: rc
    end function
    function madvise(p, n, advice) bind(C, name='madvise') result(rc)
      import :: c_ptr, c_size_t, c_int
      type(c_ptr), value :: p
      integer(c_size_t), value :: n
      integer(c_int), value :: advice
      integer(c_int) :: rc
    end function
  end interface
  abstract interface
    subroutine task_i(tid)
      integer, intent(in) :: tid
    end subroutine
    subroutine run_i()
    end subroutine
  end interface

  ! ---------------------------------------------------------------------------------------------- types
  ! Arène d'un fil : allocation par déplacement d'un pointeur dans des blocs de 32 Mio, gardés d'une exécution à l'autre.
  integer, parameter :: MAXBLK = 1024
  type arena_t
    integer(int64) :: base(MAXBLK), cap(MAXBLK)
    integer(int64) :: used = 0
    integer :: nblk = 0, cur = 0
  end type

  type, bind(C) :: entry_t  ! une entrée du répertoire des blocs : 48 octets
    integer(c_int64_t) :: lo, hi, data_off, aux_off
    integer(c_int32_t) :: width, count, enc, par
  end type
  type col_t
    character(len=1), pointer, contiguous :: base(:) => null()  ! le fichier entier
    integer(int64) :: nrows = 0, nblocks = 0, aux_count = 0
    integer(int32) :: genre = 0, vtype = 0
    type(entry_t), pointer, contiguous :: dir(:) => null()      ! répertoire
    integer(int64), pointer, contiguous :: words(:) => null()   ! zone des valeurs
    integer(int32), pointer, contiguous :: halves(:) => null()  ! la même, par demi-mots : dictionnaires, jalons, plages
    character(len=1), pointer, contiguous :: aux(:) => null()   ! zone annexe
  end type

  type, bind(C) :: cell_t  ! case de 16 octets ; clé -1 : case vide
    integer(c_int64_t) :: key, val
  end type
  type map_t
    type(cell_t), pointer, contiguous :: cells(:) => null()
    integer(int64) :: mask = 0, count = 0
    integer :: arena = 0
  end type
  type bloom_t
    integer(int64), pointer, contiguous :: bits(:) => null()
    integer(int64) :: mask = 0
  end type
  type, bind(C) :: scell_t  ! case de 32 octets ; hachage nul : case vide
    integer(c_int64_t) :: hash, ikey, ref
    integer(c_int32_t) :: len, count
  end type
  type smap_t
    type(scell_t), pointer, contiguous :: cells(:) => null()
    integer(int64) :: mask = 0, n = 0
    integer :: arena = 0
  end type

  ! Tampons de partition d'un fil : pour chaque partition, une liste de morceaux pris dans son arène.
  type, bind(C) :: pchunk_t  ! en-tête d'un morceau : 64 octets, suivis de CHUNK octets de tuples
    integer(c_int64_t) :: next
    integer(c_int32_t) :: used, pad
    integer(c_int64_t) :: fill(6)
  end type
  type parts_t
    integer(int64) :: cur(0:NPART - 1), lim(0:NPART - 1), head(0:NPART - 1), tail(0:NPART - 1)
    integer(int64) :: tsize
    integer :: arena
  end type

  type, bind(C) :: scratch_t  ! vecteurs de travail d'un fil
    integer(c_int32_t) :: a(0:VEC - 1), b(0:VEC - 1), c(0:VEC - 1), d(0:VEC - 1), e(0:VEC - 1), f(0:VEC - 1), g(0:VEC - 1)
    integer(c_int32_t) :: sel(0:VEC - 1), sel2(0:VEC - 1), sel3(0:VEC - 1), pos(0:VEC - 1), tmp(0:STEP - 1)
    integer(c_int64_t) :: x(0:VEC - 1), y(0:VEC - 1), h(0:VEC - 1)
    integer(c_int32_t) :: lens(0:BLOCK - 1), rows(0:BLOCK - 1)
  end type
  integer(int64), parameter :: SCRATCH_BYTES = 11_int64 * VEC * 4 + 4_int64 * STEP + 3_int64 * VEC * 8 + 2_int64 * BLOCK * 4
  type scratch_p
    type(scratch_t), pointer :: p => null()
  end type

  type list_t  ! liste d'entiers de 64 bits dans une arène
    integer(int64), pointer, contiguous :: v(:) => null()
    integer(int64) :: n = 0, cap = 0
    integer :: arena = 0
  end type

  type top_t
    integer(int32) :: count, len
    integer(int64) :: ikey, ref
  end type
  type top10_t
    type(top_t) :: t(0:9)
    integer :: n = 0
  end type

  ! tuples des partitions
  type, bind(C) :: t9tuple_t
    integer(c_int32_t) :: okey, nation
    integer(c_int64_t) :: amount
  end type
  type, bind(C) :: pair_t  ! (commande, date) de T9 ; (commande, quantité) de T18
    integer(c_int32_t) :: key, val
  end type
  type, bind(C) :: tstuple_t  ! TS : clé de tri, clé de commande
    integer(c_int64_t) :: key, okey
  end type
  type, bind(C) :: stuple_t
    integer(c_int64_t) :: hash, ikey, ref
    integer(c_int32_t) :: len, pad
  end type
  ! lignes de résultat
  type, bind(C) :: t9row_t
    integer(c_int64_t) :: name, year, total
    integer(c_int32_t) :: len, pad
  end type
  type, bind(C) :: t18row_t
    integer(c_int64_t) :: okey, cust, date, price, total, name
    integer(c_int32_t) :: len, pad
  end type

  ! ---------------------------------------------------------------------------------------------- état
  integer :: NT = 1
  character(len=4096) :: data_dir
  type(arena_t) :: arena(0:MAXT - 1)
  type(scratch_p) :: scratch(0:MAXT - 1)
  type(parts_t) :: parts(0:MAXT - 1), parts2(0:MAXT - 1)
  type(list_t) :: l1(0:MAXT - 1), l2(0:MAXT - 1), l3(0:MAXT - 1), l4(0:MAXT - 1)
  integer(int64) :: ctr_next = 0, ctr_n = 0  ! compteur de morceaux partagé
  integer(int32) :: year_start(0:199)        ! premier jour de chaque année à partir de 1970
  character(len=:), allocatable :: res       ! résultat canonique
  integer(int64) :: res_len = 0

  type(col_t) :: t1_ship, t1_rf, t1_ls, t1_qty, t1_ext, t1_disc, t1_tax
  integer(int32) :: t1_cut
  integer(int64) :: t1_agg(0:7, 0:5, 0:MAXT - 1)

  type(col_t) :: t6_ship, t6_disc, t6_qty, t6_ext
  integer(int32) :: t6_lo, t6_hi
  integer(int64) :: t6_sum(0:7, 0:MAXT - 1)

  type(col_t) :: t9_p_partkey, t9_p_name, t9_ps_partkey, t9_ps_suppkey, t9_ps_cost, t9_s_suppkey, t9_s_nationkey, &
                 t9_n_nationkey, t9_n_name, t9_l_partkey, t9_l_suppkey, t9_l_orderkey, t9_l_qty, t9_l_ext, t9_l_disc, &
                 t9_o_orderkey, t9_o_orderdate
  type(map_t) :: t9_part, t9_ps, t9_supp, t9_agg(0:MAXT - 1)
  type(bloom_t) :: t9_fpart

  type(col_t) :: t18_l_orderkey, t18_l_qty, t18_o_orderkey, t18_o_custkey, t18_o_orderdate, t18_o_totalprice, &
                 t18_c_custkey, t18_c_name
  type(map_t) :: t18_big, t18_cust, t18_sums(0:MAXT - 1)
  type(bloom_t) :: t18_fbig, t18_fcust

  integer(int64), parameter :: TS_RANKS = 10000  ! rangs par ligne du résultat
  type ts_out_t  ! par fil et par bloc de rangs : somme, dernière ligne
    integer(int64), pointer, contiguous :: sum(:) => null(), lkey(:) => null(), lokey(:) => null()
  end type
  type(col_t) :: ts_price, ts_date, ts_okey
  integer(int64) :: ts_pmax, ts_total, ts_nblocks
  integer(int64) :: ts_base(0:NPART - 1)  ! rang de départ de chaque partition
  integer :: ts_shift                     ! partition : écart au prix maximal décalé de ts_shift bits
  type(ts_out_t) :: ts_out(0:MAXT - 1)

  type(col_t) :: c4_uid
  integer(int64) :: c4_count(0:7, 0:MAXT - 1)

  type(col_t) :: cs_str, cs_uid, cs_counter, cs_date, cs_dch, cs_refresh
  integer(int32) :: cs_mode, cs_lo, cs_hi
  type(top10_t) :: cs_top(0:MAXT - 1)

  type(col_t) :: c20_url
  integer(int64) :: c20_count(0:7, 0:MAXT - 1)

  type, bind(C) :: near_t  ! un voisin : distance, identifiant
    real(c_float) :: d
    integer(c_int32_t) :: id
  end type
  type(col_t) :: vk_base, vk_query
  real(real32), pointer, contiguous :: vk_bv(:, :) => null(), vk_qv(:, :) => null()  ! un vecteur par colonne, lus en place
  real(real32), pointer, contiguous :: vk_qn(:) => null()
  type(near_t), pointer, contiguous :: vk_best(:, :, :) => null()  ! (rang, requête, fil)
  integer(int32) :: vk_nq = 0

contains

  subroutine die(msg)
    character(len=*), intent(in) :: msg
    write (error_unit, '(2a)') 'olap : ', msg
    stop 2, quiet=.true.
  end subroutine

  ! ---------------------------------------------------------------------------------------------- mémoire, arènes
  pure function ptr(addr) result(p)
    integer(int64), intent(in) :: addr
    type(c_ptr) :: p
    p = transfer(addr, p)
  end function

  ! Toute la mémoire du programme vient du système par zones alignées sur 2 Mio, signalées comme pages larges.
  function huge_alloc(n) result(addr)
    integer(int64), intent(in) :: n
    integer(int64) :: addr, sz
    type(c_ptr) :: p
    integer(c_int) :: rc
    sz = iand(n + HUGE_PAGE - 1, not(HUGE_PAGE - 1))
    if (posix_memalign(p, HUGE_PAGE, sz) /= 0) call die('mémoire')
    rc = madvise(p, sz, 14_c_int)  ! MADV_HUGEPAGE
    addr = transfer(p, addr)
  end function

  function arena_alloc(a, n0) result(addr)
    type(arena_t), intent(inout) :: a
    integer(int64), intent(in) :: n0
    integer(int64) :: addr, n, cap
    integer :: i
    n = iand(n0 + 63, not(63_int64))
    do
      if (a%cur > 0) then
        if (a%used + n <= a%cap(a%cur)) then
          addr = a%base(a%cur) + a%used
          a%used = a%used + n
          return
        end if
        if (a%cur < a%nblk) then
          if (a%cap(a%cur + 1) >= n) then
            a%cur = a%cur + 1
            a%used = 0
            cycle
          end if
        end if
      end if
      if (a%nblk == MAXBLK) call die('arène')
      cap = max(n, ARENA_BLOCK)
      do i = a%nblk, a%cur + 1, -1  ! le nouveau bloc prend place après le bloc en cours
        a%base(i + 1) = a%base(i)
        a%cap(i + 1) = a%cap(i)
      end do
      a%nblk = a%nblk + 1
      a%cur = a%cur + 1
      a%base(a%cur) = huge_alloc(cap)
      a%cap(a%cur) = cap
      a%used = 0
    end do
  end function

  subroutine arena_reset(a)
    type(arena_t), intent(inout) :: a
    a%cur = min(1, a%nblk)
    a%used = 0
  end subroutine

  ! ---------------------------------------------------------------------------------------------- fils persistants
  ! Les fils sont ceux d'OpenMP : créés à la première région parallèle, ils sont gardés par la bibliothèque et
  ! attendent la suivante. Le fil principal est le fil 0.
  subroutine run(fn)
    procedure(task_i) :: fn
    if (NT > 1) then
      !$omp parallel num_threads(NT) default(shared)
      call fn(omp_get_thread_num())
      !$omp end parallel
    else
      call fn(0)
    end if
  end subroutine

  subroutine nothing_task(tid)
    integer, intent(in) :: tid
    if (tid < 0) return
  end subroutine

  subroutine counter_set(n)
    integer(int64), intent(in) :: n
    ctr_next = 0
    ctr_n = n
  end subroutine

  ! Morceau suivant, ou -1 : la seule opération atomique.
  function take() result(i)
    integer(int64) :: i
    !$omp atomic capture
    i = ctr_next
    ctr_next = ctr_next + 1
    !$omp end atomic
    if (i >= ctr_n) i = -1
  end function

  ! ---------------------------------------------------------------------------------------------- colonnes
  pure function load32(s, i) result(v)
    character(len=1), intent(in) :: s(0:*)
    integer(int64), intent(in) :: i
    integer(int32) :: v
    v = transfer(s(i:i + 3), v)
  end function

  pure function load64(s, i) result(v)  ! 8 octets petit-boutistes à partir de la position i, sans alignement
    character(len=1), intent(in) :: s(0:*)
    integer(int64), intent(in) :: i
    integer(int64) :: v
    v = transfer(s(i:i + 7), v)
  end function

  function col_open(table, name) result(c)
    character(len=*), intent(in) :: table, name
    type(col_t) :: c
    character(len=1), pointer :: bytes(:)
    type(entry_t), pointer :: entries(:)
    integer(int64), pointer :: w(:)
    integer(int32), pointer :: w32(:)
    integer(int64) :: sz, addr, off_dir, off_data, off_aux
    integer :: u, ios
    open (newunit=u, file=trim(data_dir)//'/'//table//'/'//name//'.msc', access='stream', form='unformatted', &
          action='read', status='old', iostat=ios)
    if (ios /= 0) call die('ouverture de '//table//'/'//name)
    inquire (unit=u, size=sz)
    addr = huge_alloc(sz + 64)  ! la colonne est lue en entier : données chaudes, en pages larges
    call c_f_pointer(ptr(addr), bytes, [sz + 64])
    c%base(0:) => bytes
    read (u, iostat=ios) c%base(0:sz - 1)
    if (ios /= 0) call die('lecture')
    close (u)
    c%base(sz:sz + 63) = achar(0)
    if (any(c%base(0:3) /= ['M', 'S', 'C', '2'])) call die('format')
    c%genre = load32(c%base, 4_int64)
    c%vtype = load32(c%base, 8_int64)
    if (load32(c%base, 12_int64) /= BLOCK) call die('taille de bloc')
    c%nrows = load64(c%base, 16_int64)
    c%nblocks = load64(c%base, 24_int64)
    off_dir = load64(c%base, 32_int64)
    off_data = load64(c%base, 40_int64)
    off_aux = load64(c%base, 48_int64)
    c%aux_count = load64(c%base, 56_int64)
    call c_f_pointer(ptr(addr + off_dir), entries, [c%nblocks])
    c%dir(0:) => entries
    call c_f_pointer(ptr(addr + off_data), w, [(off_aux - off_data) / 8])
    c%words(0:) => w
    call c_f_pointer(ptr(addr + off_data), w32, [(off_aux - off_data) / 4])
    c%halves(0:) => w32
    call c_f_pointer(ptr(addr + off_aux), bytes, [sz + 64 - off_aux])
    c%aux(0:) => bytes
  end function

  ! Entrée d'un dictionnaire : position dans la zone annexe et longueur.
  subroutine dict_entry(c, code, off, n)
    type(col_t), intent(in) :: c
    integer(int32), intent(in) :: code
    integer(int64), intent(out) :: off
    integer(int32), intent(out) :: n
    integer(int32) :: p0, p1
    p0 = load32(c%aux, 4_int64 * code)
    p1 = load32(c%aux, 4_int64 * code + 4)
    n = p1 - p0
    off = 4 * (c%aux_count + 1) + p0
  end subroutine

  ! ---------------------------------------------------------------------------------------------- décodage
  ! Une routine par largeur, engendrée par le préprocesseur à partir de unpack.inc.
#define W 1
#include "unpack.inc"
#undef W
#define W 2
#include "unpack.inc"
#undef W
#define W 3
#include "unpack.inc"
#undef W
#define W 4
#include "unpack.inc"
#undef W
#define W 5
#include "unpack.inc"
#undef W
#define W 6
#include "unpack.inc"
#undef W
#define W 7
#include "unpack.inc"
#undef W
#define W 8
#include "unpack.inc"
#undef W
#define W 9
#include "unpack.inc"
#undef W
#define W 10
#include "unpack.inc"
#undef W
#define W 11
#include "unpack.inc"
#undef W
#define W 12
#include "unpack.inc"
#undef W
#define W 13
#include "unpack.inc"
#undef W
#define W 14
#include "unpack.inc"
#undef W
#define W 15
#include "unpack.inc"
#undef W
#define W 16
#include "unpack.inc"
#undef W
#define W 17
#include "unpack.inc"
#undef W
#define W 18
#include "unpack.inc"
#undef W
#define W 19
#include "unpack.inc"
#undef W
#define W 20
#include "unpack.inc"
#undef W
#define W 21
#include "unpack.inc"
#undef W
#define W 22
#include "unpack.inc"
#undef W
#define W 23
#include "unpack.inc"
#undef W
#define W 24
#include "unpack.inc"
#undef W
#define W 25
#include "unpack.inc"
#undef W
#define W 26
#include "unpack.inc"
#undef W
#define W 27
#include "unpack.inc"
#undef W
#define W 28
#include "unpack.inc"
#undef W
#define W 29
#include "unpack.inc"
#undef W
#define W 30
#include "unpack.inc"
#undef W
#define W 31
#include "unpack.inc"
#undef W
#define W 32
#include "unpack.inc"
#undef W

  ! Décode n valeurs de w bits, compactées à partir du mot inp(0), et leur ajoute base ; écrit des groupes entiers de 64.
  subroutine unpack_bits(inp, w, n, base, out)
    integer(int64), intent(in) :: inp(0:*)
    integer(int32), intent(in) :: w, n, base
    integer(int32), intent(out) :: out(0:*)
    if (w == 0) then
      out(0:n - 1) = base
      return
    end if
#define CASE(N) case (N); call unpack_/**/N(inp, out, n, base)
    select case (w)
    CASE(1)
    CASE(2)
    CASE(3)
    CASE(4)
    CASE(5)
    CASE(6)
    CASE(7)
    CASE(8)
    CASE(9)
    CASE(10)
    CASE(11)
    CASE(12)
    CASE(13)
    CASE(14)
    CASE(15)
    CASE(16)
    CASE(17)
    CASE(18)
    CASE(19)
    CASE(20)
    CASE(21)
    CASE(22)
    CASE(23)
    CASE(24)
    CASE(25)
    CASE(26)
    CASE(27)
    CASE(28)
    CASE(29)
    CASE(30)
    CASE(31)
    CASE(32)
    end select
  end subroutine

  ! Les mêmes valeurs aux positions pos (rangs à partir du mot inp(0)), dans l'ordre : out(i) est celle de pos(i).
  subroutine sel_bits(inp, w, base, pos, n, out)
    integer(int64), intent(in) :: inp(0:*)
    integer(int32), intent(in) :: w, base, pos(0:*), n
    integer(int32), intent(out) :: out(0:*)
    integer(int64) :: mask, bit, idx, v
    integer(int32) :: i, sh
    if (w == 0) then
      out(0:n - 1) = base
      return
    end if
    mask = shiftl(1_int64, w) - 1
    do i = 0, n - 1
      bit = int(pos(i), int64) * w
      idx = shiftr(bit, 6)
      sh = int(iand(bit, 63_int64), int32)
      v = ior(shiftr(inp(idx), sh), shiftl(shiftl(inp(idx + 1), 1), 63 - sh))
      out(i) = int(iand(v, mask), int32) + base
    end do
  end subroutine

  ! Dictionnaire : chaque code devient sa valeur.
  subroutine dict_map(dict, out, n)
    integer(int32), intent(in) :: dict(0:*), n
    integer(int32), intent(inout) :: out(0:*)
    integer(int32) :: i
    do i = 0, n - 1
      out(i) = dict(out(i))
    end do
  end subroutine

  ! Plages : les lignes [start, start + n) du bloc, remplies plage par plage à partir de celle du jalon.
  subroutine fill_runs(marks, val, fin, start, n, out)
    integer(int32), intent(in) :: marks(0:*), val(0:*), fin(0:*), start, n
    integer(int32), intent(out) :: out(0:*)
    integer(int32) :: r, row, e, last
    last = start + n
    r = marks(start / STEP)
    row = start
    do while (row < last)
      e = min(fin(r), last)
      out(row - start:e - start - 1) = val(r)
      row = e
      r = r + 1
    end do
  end subroutine

  ! Deltas : out porte les écarts d'un vecteur de n lignes ; il reçoit ses valeurs, la première étant celle du jalon.
  subroutine prefix_sum(out, n, first)
    integer(int32), intent(inout) :: out(0:*)
    integer(int32), intent(in) :: n, first
    integer(int32) :: i, v
    v = first
    out(0) = first
    do i = 1, n - 1
      v = v + out(i)
      out(i) = v
    end do
  end subroutine

  ! Décode n valeurs du bloc b à partir de la ligne start (multiple de 64 ; de STEP si le bloc est en plages ou en
  ! deltas). Hors plages, écrit des groupes entiers de 64.
  subroutine unpack(c, b, start, n, out)
    type(col_t), intent(in) :: c
    integer(int64), intent(in) :: b
    integer(int32), intent(in) :: start, n
    integer(int32), intent(out) :: out(0:*)
    integer(int32) :: w, par, o, m, dmin
    integer(int64) :: off, h
    w = c%dir(b)%width
    par = c%dir(b)%par
    off = c%dir(b)%data_off / 8  ! premier mot du bloc
    h = 2 * off                  ! le même, en demi-mots
    select case (c%dir(b)%enc)
    case (ENC_FOR)
      call unpack_bits(c%words(off + int(start / 64, int64) * w:), w, n, int(c%dir(b)%lo, int32), out)
    case (ENC_DICT)  ! le dictionnaire, complété à un mot, puis les codes
      call unpack_bits(c%words(off + (par + 1) / 2 + int(start / 64, int64) * w:), w, n, 0, out)
      call dict_map(c%halves(h:), out, n)
    case (ENC_RLE)   ! jalons, valeurs, fins
      call fill_runs(c%halves(h:), c%halves(h + BLOCK / STEP:), c%halves(h + BLOCK / STEP + par:), start, n, out)
    case default     ! deltas : premières valeurs des vecteurs, plus petit écart, puis les écarts
      dmin = c%halves(h + BLOCK / STEP)
      off = off + (BLOCK / STEP + 2) / 2
      do o = 0, n - 1, STEP  ! vecteur par vecteur : chacun repart de son jalon
        m = min(n - o, STEP)
        call unpack_bits(c%words(off + int((start + o) / 64, int64) * w:), w, m, dmin, out(o))
        call prefix_sum(out(o), m, c%halves(h + (start + o) / STEP))
      end do
    end select
  end subroutine

  ! Décode les valeurs du bloc b aux positions pos (lignes dans le bloc), dans l'ordre : out(i) est celle de pos(i).
  ! Sur un bloc en plages ou en deltas, le vecteur qui porte la position est décodé en entier dans tmp.
  subroutine unpack_sel(c, b, pos, n, out, tmp)
    type(col_t), intent(in) :: c
    integer(int64), intent(in) :: b
    integer(int32), intent(in) :: pos(0:*), n
    integer(int32), intent(out) :: out(0:*)
    integer(int32), intent(inout) :: tmp(0:*)
    integer(int32) :: w, par, i, p, v, cur
    integer(int64) :: off
    w = c%dir(b)%width
    par = c%dir(b)%par
    off = c%dir(b)%data_off / 8
    select case (c%dir(b)%enc)
    case (ENC_FOR)
      call sel_bits(c%words(off:), w, int(c%dir(b)%lo, int32), pos, n, out)
    case (ENC_DICT)
      call sel_bits(c%words(off + (par + 1) / 2:), w, 0, pos, n, out)
      call dict_map(c%halves(2 * off:), out, n)
    case default
      cur = -1
      do i = 0, n - 1
        p = pos(i)
        v = p / STEP
        if (v /= cur) then
          cur = v
          call unpack(c, b, v * STEP, min(c%dir(b)%count - v * STEP, STEP), tmp)
        end if
        out(i) = tmp(p - v * STEP)
      end do
    end select
  end subroutine

  ! ---------------------------------------------------------------------------------------------- hachage
  pure elemental function hash64(k) result(h)
    integer(int64), intent(in) :: k
    integer(int64) :: h
    h = k * HK1
    h = ieor(h, shiftr(h, 32))
  end function

  ! Octets : deux voies de mots de 64 bits ; le dernier mot, incomplet, est masqué (8 octets lisibles après la fin).
  pure function hash_bytes(s, p0, n0) result(h)
    character(len=1), intent(in) :: s(0:*)
    integer(int64), intent(in) :: p0
    integer(int32), intent(in) :: n0
    integer(int64) :: h, h1, h2, p
    integer(int32) :: n
    p = p0
    n = n0
    h1 = ieor(HK1, int(n, int64))
    h2 = HK2
    do while (n >= 16)
      h1 = ieor(ishftc(h1, 5), load64(s, p)) * HK1
      h2 = ieor(ishftc(h2, 5), load64(s, p + 8)) * HK2
      p = p + 16
      n = n - 16
    end do
    if (n >= 8) then
      h1 = ieor(ishftc(h1, 5), load64(s, p)) * HK1
      p = p + 8
      n = n - 8
    end if
    if (n > 0) h2 = ieor(ishftc(h2, 5), iand(load64(s, p), shiftl(1_int64, 8 * n) - 1)) * HK2
    h = ieor(h1, ishftc(h2, 32)) * HK1
    h = ieor(h, shiftr(h, 32))
    if (h == 0) h = 1  ! 0 marque une case vide
  end function

  pure function part_of(h) result(k)
    integer(int64), intent(in) :: h
    integer(int32) :: k
    k = int(shiftr(h, 64 - PBITS), int32)
  end function

  ! Hachages d'un vecteur de clés.
  subroutine hash_ints(n, key, h)
    integer(int32), intent(in) :: n, key(0:*)
    integer(int64), intent(out) :: h(0:*)
    integer(int32) :: i
    do i = 0, n - 1
      h(i) = hash64(int(key(i), int64))
    end do
  end subroutine

  subroutine hash_longs(n, key, h)
    integer(int32), intent(in) :: n
    integer(int64), intent(in) :: key(0:*)
    integer(int64), intent(out) :: h(0:*)
    integer(int32) :: i
    do i = 0, n - 1
      h(i) = hash64(key(i))
    end do
  end subroutine

  ! ---------------------------------------------------------------------------------------------- table de hachage
  ! Adressage ouvert, sondage linéaire, capacité en puissance de deux, clé et valeur dans la même case ; doublement
  ! quand la table est à moitié pleine. Les fonctions rendent le rang de la case, ou -1.
  subroutine map_init(m, a, cap)
    type(map_t), intent(out) :: m
    integer, intent(in) :: a
    integer(int64), intent(in) :: cap
    type(cell_t), pointer :: cells(:)
    integer(int64), pointer :: words(:)
    integer(int64) :: addr
    addr = arena_alloc(arena(a), cap * 16)
    call c_f_pointer(ptr(addr), cells, [cap])
    m%cells(0:) => cells
    call c_f_pointer(ptr(addr), words, [2 * cap])  ! les cases vues comme des mots : le remplissage est un memset
    words = -1
    m%arena = a
    m%mask = cap - 1
    m%count = 0
  end subroutine

  pure function pow2_for(n) result(cap)  ! capacité pour n clés : au moins le double, 16 au moins
    integer(int64), intent(in) :: n
    integer(int64) :: cap
    cap = 16
    do while (cap < 2 * n)
      cap = cap * 2
    end do
  end function

  pure function pow2_start(n) result(cap)  ! capacité de départ d'une table d'agrégation qui recevra n tuples
    integer(int64), intent(in) :: n
    integer(int64) :: cap
    cap = pow2_for(n / 8)
  end function

  pure function map_find_h(m, key, h) result(i)  ! h : hash64 de la clé
    type(map_t), intent(in) :: m
    integer(int64), intent(in) :: key, h
    integer(int64) :: i
    i = iand(h, m%mask)
    do
      if (m%cells(i)%key == key) return
      if (m%cells(i)%key == -1) exit
      i = iand(i + 1, m%mask)
    end do
    i = -1
  end function

  pure function map_find(m, key) result(i)
    type(map_t), intent(in) :: m
    integer(int64), intent(in) :: key
    integer(int64) :: i
    i = map_find_h(m, key, hash64(key))
  end function

  subroutine map_grow(m)
    type(map_t), intent(inout) :: m
    type(map_t) :: old
    integer(int64) :: i, j
    old = m
    call map_init(m, old%arena, 2 * (old%mask + 1))
    do j = 0, old%mask
      if (old%cells(j)%key /= -1) then
        i = iand(hash64(old%cells(j)%key), m%mask)
        do while (m%cells(i)%key /= -1)
          i = iand(i + 1, m%mask)
        end do
        m%cells(i) = old%cells(j)
      end if
    end do
    m%count = old%count
  end subroutine

  ! Rend le rang de la case de la clé, créée avec la valeur 0 si elle manquait (fresh le dit).
  function map_upsert(m, key, fresh) result(i)
    type(map_t), intent(inout) :: m
    integer(int64), intent(in) :: key
    logical, intent(out) :: fresh
    integer(int64) :: i
    if ((m%count + 1) * 2 > m%mask + 1) call map_grow(m)
    i = iand(hash64(key), m%mask)
    do
      if (m%cells(i)%key == key) then
        fresh = .false.
        return
      end if
      if (m%cells(i)%key == -1) then
        m%cells(i)%key = key
        m%cells(i)%val = 0
        m%count = m%count + 1
        fresh = .true.
        return
      end if
      i = iand(i + 1, m%mask)
    end do
  end function

  ! Filtre de Bloom par blocs, devant les sondes de semi-jointure : 16 bits par clé, deux bits dans un même mot.
  subroutine bloom_init(f, a, nkeys)
    type(bloom_t), intent(out) :: f
    integer, intent(in) :: a
    integer(int64), intent(in) :: nkeys
    integer(int64), pointer :: bits(:)
    integer(int64) :: nwords
    nwords = 64
    do while (nwords * 4 < nkeys)
      nwords = nwords * 2
    end do
    call c_f_pointer(ptr(arena_alloc(arena(a), nwords * 8)), bits, [nwords])
    f%bits(0:) => bits
    f%bits = 0
    f%mask = nwords - 1
  end subroutine

  pure function bloom_bits(h) result(m)
    integer(int64), intent(in) :: h
    integer(int64) :: m
    m = ior(shiftl(1_int64, iand(h, 63_int64)), shiftl(1_int64, iand(shiftr(h, 6), 63_int64)))
  end function

  subroutine bloom_add(f, h)
    type(bloom_t), intent(inout) :: f
    integer(int64), intent(in) :: h
    integer(int64) :: i
    i = iand(shiftr(h, 12), f%mask)
    f%bits(i) = ior(f%bits(i), bloom_bits(h))
  end subroutine

  pure function bloom_test(f, h) result(yes)
    type(bloom_t), intent(in) :: f
    integer(int64), intent(in) :: h
    logical :: yes
    integer(int64) :: m
    m = bloom_bits(h)
    yes = iand(f%bits(iand(shiftr(h, 12), f%mask)), m) == m
  end function

  ! Même table pour des clés faites d'un entier et d'une chaîne : la case garde le hachage, l'entier, la position et
  ! la longueur de la chaîne, et un compte.
  subroutine smap_init(m, a, cap)
    type(smap_t), intent(out) :: m
    integer, intent(in) :: a
    integer(int64), intent(in) :: cap
    type(scell_t), pointer :: cells(:)
    integer(int64), pointer :: words(:)
    integer(int64) :: addr
    addr = arena_alloc(arena(a), cap * 32)
    call c_f_pointer(ptr(addr), cells, [cap])
    m%cells(0:) => cells
    call c_f_pointer(ptr(addr), words, [4 * cap])
    words = 0
    m%arena = a
    m%mask = cap - 1
    m%n = 0
  end subroutine

  subroutine smap_grow(m)
    type(smap_t), intent(inout) :: m
    type(smap_t) :: old
    integer(int64) :: i, j
    old = m
    call smap_init(m, old%arena, 2 * (old%mask + 1))
    do j = 0, old%mask
      if (old%cells(j)%hash /= 0) then
        i = iand(old%cells(j)%hash, m%mask)
        do while (m%cells(i)%hash /= 0)
          i = iand(i + 1, m%mask)
        end do
        m%cells(i) = old%cells(j)
      end if
    end do
    m%n = old%n
  end subroutine

  ! Égalité de n octets, par la comparaison de chaînes du langage : les deux arguments sont associés aux n
  ! caractères qui partent de l'élément passé.
  pure function same_long(a, b, n) result(yes)
    integer(int32), intent(in) :: n
    character(len=n), intent(in) :: a(1), b(1)
    logical :: yes
    yes = a(1) == b(1)
  end function

  ! Égalité des n octets qui partent des positions i et j. Chaînes courtes : par mots de 8 octets, le dernier masqué
  ! (8 octets lisibles après la fin), sans appel ; chaînes longues : par la comparaison du langage (memcmp).
  pure function same(s, i, j, n) result(yes)
    character(len=1), intent(in) :: s(0:*)
    integer(int64), intent(in) :: i, j
    integer(int32), intent(in) :: n
    logical :: yes
    integer(int64) :: k
    if (n >= 32) then
      yes = same_long(s(i), s(j), n)
      return
    end if
    yes = .false.
    k = 0
    do while (k + 8 <= n)
      if (load64(s, i + k) /= load64(s, j + k)) return
      k = k + 8
    end do
    if (k < n) then
      if (iand(ieor(load64(s, i + k), load64(s, j + k)), shiftl(1_int64, 8 * (n - k)) - 1) /= 0) return
    end if
    yes = .true.
  end function

  subroutine smap_add(m, bytes, hash, ikey, ref, n)
    type(smap_t), intent(inout) :: m
    character(len=1), intent(in) :: bytes(0:*)
    integer(int64), intent(in) :: hash, ikey, ref
    integer(int32), intent(in) :: n
    integer(int64) :: i
    if ((m%n + 1) * 2 > m%mask + 1) call smap_grow(m)
    i = iand(hash, m%mask)
    do
      if (m%cells(i)%hash == hash) then
        if (m%cells(i)%ikey == ikey .and. m%cells(i)%len == n) then
          if (same(bytes, m%cells(i)%ref, ref, n)) then
            m%cells(i)%count = m%cells(i)%count + 1
            return
          end if
        end if
      end if
      if (m%cells(i)%hash == 0) then
        m%cells(i) = scell_t(hash, ikey, ref, n, 1)
        m%n = m%n + 1
        return
      end if
      i = iand(i + 1, m%mask)
    end do
  end subroutine

  ! ---------------------------------------------------------------------------------------------- sélection, T1
  ! 1 si lo <= v <= hi, 0 sinon, par l'arithmétique seule : v - lo et hi - v, calculés sur 64 bits, sont tous deux
  ! positifs ou nuls quand v est dans l'intervalle ; le bit de signe de leur « ou » dit le contraire. Écrit avec des
  ! comparaisons (merge, .and.), le test est compilé en saut dès que les bornes sont des constantes.
  pure elemental function between(v, lo, hi) result(r)
    integer(int32), intent(in) :: v, lo, hi
    integer(int64) :: r
    r = 1 - shiftr(ior(int(v, int64) - lo, int(hi, int64) - v), 63)
  end function

  ! Positions (base + i) des valeurs v(i) comprises entre lo et hi, bornes comprises ; sans branchement.
  function sel_between(v, n, lo, hi, base, pos) result(k)
    integer(int32), intent(in) :: v(0:*), n, lo, hi, base
    integer(int32), intent(out) :: pos(0:*)
    integer(int32) :: k
    integer(int64) :: i, q
    q = 0
    do i = 0, n - 1
      pos(q) = base + int(i, int32)
      q = q + between(v(i), lo, hi)
    end do
    k = int(q, int32)
  end function

  ! Parmi n entrées (position, charge) : garde celles dont la valeur v(i) est entre lo et hi.
  function keep_between(v, pos_in, pay_in, n, lo, hi, pos_out, pay_out) result(k)
    integer(int32), intent(in) :: v(0:*), pos_in(0:*), pay_in(0:*), n, lo, hi
    integer(int32), intent(out) :: pos_out(0:*), pay_out(0:*)
    integer(int32) :: k
    integer(int64) :: i, q
    q = 0
    do i = 0, n - 1
      pos_out(q) = pos_in(i)
      pay_out(q) = pay_in(i)
      q = q + between(v(i), lo, hi)
    end do
    k = int(q, int32)
  end function

  ! Les trois primitives de T1 sur un vecteur : prix remisé, prix taxé, groupe.
  subroutine t1_expr(n, ext, disc, tax, rf, ls, x, y, g)
    integer(int32), intent(in) :: n, ext(0:*), disc(0:*), tax(0:*), rf(0:*), ls(0:*)
    integer(int64), intent(out) :: x(0:*), y(0:*)
    integer(int32), intent(out) :: g(0:*)
    integer(int32) :: i
    do i = 0, n - 1
      x(i) = int(ext(i), int64) * (100 - disc(i))
    end do
    do i = 0, n - 1
      y(i) = x(i) * (100 + tax(i))
    end do
    do i = 0, n - 1
      g(i) = rf(i) * 2 + ls(i)
    end do
  end subroutine

  ! Agrégation de T1 : un vecteur de n lignes dans le tableau des six groupes ; avec une sélection, les k lignes de sel.
  subroutine t1_aggregate(agg, grp, qty, ext, disc, dp, ch, n)
    integer(int64), intent(inout) :: agg(0:7, 0:5)
    integer(int32), intent(in) :: grp(0:*), qty(0:*), ext(0:*), disc(0:*), n
    integer(int64), intent(in) :: dp(0:*), ch(0:*)
    integer(int32) :: i, g
    do i = 0, n - 1
      g = grp(i)
      agg(0, g) = agg(0, g) + qty(i)
      agg(1, g) = agg(1, g) + ext(i)
      agg(2, g) = agg(2, g) + dp(i)
      agg(3, g) = agg(3, g) + ch(i)
      agg(4, g) = agg(4, g) + disc(i)
      agg(5, g) = agg(5, g) + 1
    end do
  end subroutine

  subroutine t1_aggregate_sel(agg, grp, qty, ext, disc, dp, ch, sel, k)
    integer(int64), intent(inout) :: agg(0:7, 0:5)
    integer(int32), intent(in) :: grp(0:*), qty(0:*), ext(0:*), disc(0:*), sel(0:*), k
    integer(int64), intent(in) :: dp(0:*), ch(0:*)
    integer(int32) :: i, j, g
    do j = 0, k - 1
      i = sel(j)
      g = grp(i)
      agg(0, g) = agg(0, g) + qty(i)
      agg(1, g) = agg(1, g) + ext(i)
      agg(2, g) = agg(2, g) + dp(i)
      agg(3, g) = agg(3, g) + ch(i)
      agg(4, g) = agg(4, g) + disc(i)
      agg(5, g) = agg(5, g) + 1
    end do
  end subroutine

  ! ---------------------------------------------------------------------------------------------- partitions
  subroutine parts_init(p, a, tsize)
    type(parts_t), intent(out) :: p
    integer, intent(in) :: a
    integer(int64), intent(in) :: tsize
    p%cur = 0
    p%lim = 0
    p%head = 0
    p%tail = 0
    p%tsize = tsize
    p%arena = a
  end subroutine

  function parts_chunk(p, k) result(t)
    type(parts_t), intent(inout) :: p
    integer(int32), intent(in) :: k
    integer(int64) :: t, ch
    type(pchunk_t), pointer :: c, last
    ch = arena_alloc(arena(p%arena), 64 + CHUNK)
    call c_f_pointer(ptr(ch), c)
    c%next = 0
    c%used = 0
    if (p%tail(k) /= 0) then
      call c_f_pointer(ptr(p%tail(k)), last)
      last%used = int(p%cur(k) - (p%tail(k) + 64), int32)
      last%next = ch
    else
      p%head(k) = ch
    end if
    p%tail(k) = ch
    t = ch + 64
    p%cur(k) = t
    p%lim(k) = t + CHUNK / p%tsize * p%tsize
  end function

  ! Adresse du prochain tuple de la partition k, dans t : une macro, pour que l'ajout soit intégré en ligne dans les
  ! boucles de répartition (le compilateur n'y intègre pas une fonction, et le langage n'a pas de directive pour).
#define PARTS_PUSH(p, k, t) t = p%cur(k); if (t == p%lim(k)) t = parts_chunk(p, k); p%cur(k) = t + p%tsize

  subroutine parts_close(p)
    type(parts_t), intent(inout) :: p
    type(pchunk_t), pointer :: last
    integer(int32) :: k
    do k = 0, NPART - 1
      if (p%tail(k) /= 0) then
        call c_f_pointer(ptr(p%tail(k)), last)
        last%used = int(p%cur(k) - (p%tail(k) + 64), int32)
      end if
    end do
  end subroutine

  function parts_count(k) result(n)  ! tuples de la partition k dans les tampons de tous les fils
    integer(int32), intent(in) :: k
    integer(int64) :: n, ch
    type(pchunk_t), pointer :: c
    integer :: t
    n = 0
    do t = 0, NT - 1
      ch = parts(t)%head(k)
      do while (ch /= 0)
        call c_f_pointer(ptr(ch), c)
        n = n + c%used / parts(t)%tsize
        ch = c%next
      end do
    end do
  end function

  ! ---------------------------------------------------------------------------------------------- listes
  subroutine list_init(l, a)
    type(list_t), intent(out) :: l
    integer, intent(in) :: a
    l%n = 0
    l%cap = 0
    l%arena = a
  end subroutine

  subroutine list_push(l, x)
    type(list_t), intent(inout) :: l
    integer(int64), intent(in) :: x
    integer(int64), pointer :: v(:)
    integer(int64) :: cap
    if (l%n == l%cap) then
      cap = 1024
      if (l%cap > 0) cap = 2 * l%cap
      call c_f_pointer(ptr(arena_alloc(arena(l%arena), cap * 8)), v, [cap])
      if (l%n > 0) v(1:l%n) = l%v(0:l%n - 1)
      l%v(0:) => v
      l%cap = cap
    end if
    l%v(l%n) = x
    l%n = l%n + 1
  end subroutine

  ! ---------------------------------------------------------------------------------------------- résultat
  subroutine out_str(s)
    character(len=*), intent(in) :: s
    character(len=:), allocatable :: grown
    integer(int64) :: n
    n = len(s, int64)
    if (res_len + n > len(res, int64)) then
      allocate (character(len=2 * (res_len + n) + 4096) :: grown)
      grown(1:res_len) = res(1:res_len)
      call move_alloc(grown, res)
    end if
    res(res_len + 1:res_len + n) = s
    res_len = res_len + n
  end subroutine

  subroutine out_bytes(s, off, n)  ! n octets de s à partir de la position off
    character(len=1), intent(in) :: s(0:*)
    integer(int64), intent(in) :: off
    integer(int32), intent(in) :: n
    character(len=n) :: buf
    integer(int32) :: i
    do i = 1, n
      buf(i:i) = s(off + i - 1)
    end do
    call out_str(buf)
  end subroutine

  function itoa(v) result(s)
    integer(int64), intent(in) :: v
    character(len=:), allocatable :: s
    character(len=24) :: buf
    integer(int64) :: x
    integer :: p
    p = 24
    x = v
    do
      buf(p:p) = achar(48 + abs(mod(x, 10_int64)))
      p = p - 1
      x = x / 10
      if (x == 0) exit
    end do
    if (v < 0) then
      buf(p:p) = '-'
      p = p - 1
    end if
    s = buf(p + 1:24)
  end function

  subroutine out_int(v)
    integer(int64), intent(in) :: v
    call out_str(itoa(v))
  end subroutine

  function fnv1a(s, n) result(h)
    character(len=*), intent(in) :: s
    integer(int64), intent(in) :: n
    integer(int64) :: h, i
    h = int(z'CBF29CE484222325', int64)
    do i = 1, n
      h = ieor(h, int(ichar(s(i:i)), int64)) * int(z'100000001B3', int64)
    end do
  end function

  function hex16(h) result(s)
    integer(int64), intent(in) :: h
    character(len=16) :: s
    character(len=16), parameter :: digits = '0123456789abcdef'
    integer :: i, d
    do i = 0, 15
      d = int(iand(shiftr(h, 60 - 4 * i), 15_int64)) + 1
      s(i + 1:i + 1) = digits(d:d)
    end do
  end function

  ! ---------------------------------------------------------------------------------------------- dates
  pure function days_from_civil(y0, m, d) result(days)  ! jours depuis le 1er janvier 1970
    integer(int32), intent(in) :: y0, m, d
    integer(int32) :: days, y, era, yoe, doy, doe
    y = y0
    if (m <= 2) y = y - 1
    era = merge(y, y - 399, y >= 0) / 400
    yoe = y - era * 400
    doy = (153 * (m + merge(-3, 9, m > 2)) + 2) / 5 + d - 1
    doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
    days = era * 146097 + doe - 719468
  end function

  pure function year_of(days) result(y)
    integer(int32), intent(in) :: days
    integer(int32) :: y
    y = days / 366
    do while (year_start(y + 1) <= days)
      y = y + 1
    end do
    y = 1970 + y
  end function

  ! ---------------------------------------------------------------------------------------------- sous-chaînes
  pure function zero_bytes(x) result(z)  ! bit de poids fort de chaque octet nul de x, exactement
    integer(int64), intent(in) :: x
    integer(int64) :: z
    z = iand(not(ior(iand(x, not(HIGHS)) + not(HIGHS), x)), HIGHS)
  end function

  ! Lignes d'un bloc de chaînes qui contiennent l'aiguille (m octets, 2 au moins) : les octets du bloc sont parcourus
  ! d'un trait, par mots de 8 octets ; une position est candidate si elle porte le premier octet de l'aiguille et si
  ! la position décalée de m - 1 porte le dernier. Une occurrence compte si elle tient dans une ligne, et une ligne
  ! compte une fois.
  function search_block(buf, nbytes, lens, needle, m, rows) result(k)
    character(len=1), intent(in) :: buf(0:*)
    integer(int64), intent(in) :: nbytes
    integer(int32), intent(in) :: lens(0:*), m
    character(len=*), intent(in) :: needle
    integer(int32), intent(out) :: rows(0:*)
    integer(int32) :: k, r, j
    integer(int64) :: row_end, first, last, starts, i, q, cand, next, at
    logical :: eq
    r = 0
    k = 0
    row_end = 0
    if (nbytes > 0) row_end = lens(0)
    first = ONES * ichar(needle(1:1))
    last = ONES * ichar(needle(m:m))
    starts = 0  ! positions de départ possibles : [0, starts)
    if (nbytes >= m) starts = nbytes - m + 1
    i = 0
    do while (i < starts)
      cand = 0
      do while (i + 8 <= starts)  ! boucle serrée sur les mots sans candidate
        cand = zero_bytes(ior(ieor(load64(buf, i), first), ieor(load64(buf, i + m - 1), last)))
        if (cand /= 0) exit
        i = i + 8
      end do
      if (cand == 0) then  ! fin du bloc : moins de 8 positions, octet par octet
        do q = i, starts - 1
          if (buf(q) == needle(1:1) .and. buf(q + m - 1) == needle(m:m)) cand = ior(cand, shiftl(128_int64, 8 * (q - i)))
        end do
      end if
      next = i + 8
      do while (cand /= 0)
        at = i + shiftr(trailz(cand), 3)
        cand = iand(cand, cand - 1)
        eq = .true.
        do j = 1, m - 2
          if (buf(at + j) /= needle(j + 1:j + 1)) then
            eq = .false.
            exit
          end if
        end do
        if (.not. eq) cycle
        do while (row_end <= at)
          r = r + 1
          row_end = row_end + lens(r)
        end do
        if (at + m <= row_end) then  ! la suite de la ligne est sautée
          rows(k) = r
          k = k + 1
          next = row_end
          exit
        end if
      end do
      i = next
    end do
  end function

  ! Longueurs d'un bloc de chaînes (dans lens) ; rend le nombre de ses octets.
  function block_lengths(c, b, lens) result(total)
    type(col_t), intent(in) :: c
    integer(int64), intent(in) :: b
    integer(int32), intent(out) :: lens(0:*)
    integer(int64) :: total
    integer(int32) :: n, i
    n = c%dir(b)%count
    call unpack(c, b, 0, n, lens)
    total = 0
    do i = 0, n - 1
      total = total + lens(i)
    end do
  end function

  ! ---------------------------------------------------------------------------------------------- dix premiers
  ! Comparaison de deux suites de n octets : -1, 0 ou 1.
  pure function cmp_bytes(s, i, j, n) result(c)
    character(len=1), intent(in) :: s(0:*)
    integer(int64), intent(in) :: i, j
    integer(int32), intent(in) :: n
    integer(int32) :: c, q
    c = 0
    do q = 0, n - 1
      if (s(i + q) /= s(j + q)) then
        c = merge(-1, 1, ichar(s(i + q)) < ichar(s(j + q)))
        return
      end if
    end do
  end function

  ! Ordre : compte décroissant, entier croissant, chaîne croissante.
  function top_before(bytes, a, b) result(yes)
    character(len=1), intent(in) :: bytes(0:*)
    type(top_t), intent(in) :: a, b
    logical :: yes
    integer(int32) :: c
    if (a%count /= b%count) then
      yes = a%count > b%count
    else if (a%ikey /= b%ikey) then
      yes = a%ikey < b%ikey
    else
      c = cmp_bytes(bytes, a%ref, b%ref, min(a%len, b%len))
      if (c /= 0) then
        yes = c < 0
      else
        yes = a%len < b%len
      end if
    end if
  end function

  subroutine top_add(t, bytes, x)
    type(top10_t), intent(inout) :: t
    character(len=1), intent(in) :: bytes(0:*)
    type(top_t), intent(in) :: x
    integer :: i
    if (t%n == 10) then
      if (.not. top_before(bytes, x, t%t(9))) return
      i = 9
    else
      i = t%n
      t%n = t%n + 1
    end if
    do while (i > 0)
      if (.not. top_before(bytes, x, t%t(i - 1))) exit
      t%t(i) = t%t(i - 1)
      i = i - 1
    end do
    t%t(i) = x
  end subroutine

  ! ============================================================================================== T1 (TPC-H Q1)
  subroutine t1_task(tid)
    integer, intent(in) :: tid
    type(scratch_t), pointer :: s
    integer(int64) :: agg(0:7, 0:5), b
    integer(int32) :: st, n, cnt, k
    logical :: whole
    s => scratch(tid)%p
    agg = 0
    do
      b = take()
      if (b < 0) exit
      if (t1_ship%dir(b)%lo > t1_cut) cycle  ! bloc exclu par sa carte de zones
      whole = t1_ship%dir(b)%hi <= t1_cut    ! bloc retenu en entier : le filtre n'est pas évalué
      cnt = t1_ship%dir(b)%count
      do st = 0, cnt - 1, VEC
        n = min(cnt - st, VEC)
        call unpack(t1_rf, b, st, n, s%a)
        call unpack(t1_ls, b, st, n, s%b)
        call unpack(t1_qty, b, st, n, s%c)
        call unpack(t1_ext, b, st, n, s%d)
        call unpack(t1_disc, b, st, n, s%e)
        call unpack(t1_tax, b, st, n, s%f)
        call t1_expr(n, s%d, s%e, s%f, s%a, s%b, s%x, s%y, s%g)
        if (whole) then
          call t1_aggregate(agg, s%g, s%c, s%d, s%e, s%x, s%y, n)
        else
          call unpack(t1_ship, b, st, n, s%pos)
          k = sel_between(s%pos, n, INT32_MIN, t1_cut, 0, s%sel)
          call t1_aggregate_sel(agg, s%g, s%c, s%d, s%e, s%x, s%y, s%sel, k)
        end if
      end do
    end do
    t1_agg(:, :, tid) = agg
  end subroutine

  subroutine t1_open()
    t1_ship = col_open('lineitem', 'l_shipdate')
    t1_rf = col_open('lineitem', 'l_returnflag')
    t1_ls = col_open('lineitem', 'l_linestatus')
    t1_qty = col_open('lineitem', 'l_quantity')
    t1_ext = col_open('lineitem', 'l_extendedprice')
    t1_disc = col_open('lineitem', 'l_discount')
    t1_tax = col_open('lineitem', 'l_tax')
    t1_cut = days_from_civil(1998, 9, 2)
  end subroutine

  subroutine t1_run()
    integer(int64) :: a(0:7), off
    integer(int32) :: g, n, j
    integer :: t
    call counter_set(t1_ship%nblocks)
    call run(t1_task)
    do g = 0, 5
      a = 0
      do t = 0, NT - 1
        a = a + t1_agg(:, g, t)
      end do
      if (a(5) == 0) cycle
      call dict_entry(t1_rf, g / 2, off, n)
      call out_bytes(t1_rf%aux, off, n)
      call out_str('|')
      call dict_entry(t1_ls, mod(g, 2), off, n)
      call out_bytes(t1_ls%aux, off, n)
      do j = 0, 5
        call out_str('|')
        call out_int(a(j))
      end do
      call out_str(new_line('a'))
    end do
  end subroutine

  ! ============================================================================================== T6 (TPC-H Q6)
  subroutine t6_task(tid)
    integer, intent(in) :: tid
    type(scratch_t), pointer :: s
    integer(int64) :: total, b
    integer(int32) :: st, n, cnt, k, k2, k3, i
    s => scratch(tid)%p
    total = 0
    do
      b = take()
      if (b < 0) exit
      if (t6_ship%dir(b)%hi < t6_lo .or. t6_ship%dir(b)%lo >= t6_hi) cycle
      cnt = t6_ship%dir(b)%count
      do st = 0, cnt - 1, VEC
        n = min(cnt - st, VEC)
        call unpack(t6_ship, b, st, n, s%a)
        k = sel_between(s%a, n, t6_lo, t6_hi - 1, st, s%pos)
        if (k == 0) cycle
        call unpack_sel(t6_disc, b, s%pos, k, s%b, s%tmp)
        k2 = keep_between(s%b, s%pos, s%b, k, 5, 7, s%sel, s%c)
        if (k2 == 0) cycle
        call unpack_sel(t6_qty, b, s%sel, k2, s%d, s%tmp)
        k3 = keep_between(s%d, s%sel, s%c, k2, INT32_MIN, 2399, s%sel2, s%e)
        if (k3 == 0) cycle
        call unpack_sel(t6_ext, b, s%sel2, k3, s%f, s%tmp)
        do i = 0, k3 - 1
          total = total + int(s%f(i), int64) * s%e(i)
        end do
      end do
    end do
    t6_sum(0, tid) = total
  end subroutine

  subroutine t6_open()
    t6_ship = col_open('lineitem', 'l_shipdate')
    t6_disc = col_open('lineitem', 'l_discount')
    t6_qty = col_open('lineitem', 'l_quantity')
    t6_ext = col_open('lineitem', 'l_extendedprice')
    t6_lo = days_from_civil(1994, 1, 1)
    t6_hi = days_from_civil(1995, 1, 1)
  end subroutine

  subroutine t6_run()
    integer(int64) :: total
    integer :: t
    call counter_set(t6_ship%nblocks)
    call run(t6_task)
    total = 0
    do t = 0, NT - 1
      total = total + t6_sum(0, t)
    end do
    call out_int(total)
    call out_str(new_line('a'))
  end subroutine

  ! ============================================================================================== T9 (TPC-H Q9)
  ! 1. part : noms qui contiennent « green » -> ensemble de pièces (table et filtre de Bloom) ;
  ! 2. partsupp : lignes de ces pièces -> (pièce, fournisseur) -> coût ; 3. supplier -> nation ;
  ! 4. lineitem : lignes de ces pièces, montant et nation, réparties par commande ;
  ! 5. orders : (commande, date) réparties de même ; 6. par partition : table des lignes de lineitem, sondée par les
  !    commandes ; agrégat par nation et année.
  subroutine t9_part_task(tid)
    integer, intent(in) :: tid
    type(scratch_t), pointer :: s
    integer(int64) :: b, nbytes
    integer(int32) :: k, i, j, n
    s => scratch(tid)%p
    call list_init(l1(tid), tid)
    do
      b = take()
      if (b < 0) exit
      nbytes = block_lengths(t9_p_name, b, s%lens)
      k = search_block(t9_p_name%aux(t9_p_name%dir(b)%aux_off:), nbytes, s%lens, 'green', 5, s%rows)
      do i = 0, k - 1, VEC
        n = min(k - i, VEC)
        call unpack_sel(t9_p_partkey, b, s%rows(i), n, s%a, s%tmp)
        do j = 0, n - 1
          call list_push(l1(tid), int(s%a(j), int64))
        end do
      end do
    end do
  end subroutine

  ! Positions (dans le bloc) et clés des lignes d'un vecteur dont la clé est dans l'ensemble des pièces.
  function t9_semi(key, n, st, pos, out) result(k)
    integer(int32), intent(in) :: key(0:*), n, st
    integer(int32), intent(out) :: pos(0:*), out(0:*)
    integer(int32) :: k, i
    integer(int64) :: h
    k = 0
    do i = 0, n - 1
      h = hash64(int(key(i), int64))
      if (bloom_test(t9_fpart, h)) then
        if (map_find_h(t9_part, int(key(i), int64), h) >= 0) then
          pos(k) = st + i
          out(k) = key(i)
          k = k + 1
        end if
      end if
    end do
  end function

  subroutine t9_ps_task(tid)
    integer, intent(in) :: tid
    type(scratch_t), pointer :: s
    integer(int64) :: b
    integer(int32) :: cnt, st, n, k, i
    s => scratch(tid)%p
    call list_init(l1(tid), tid)
    call list_init(l2(tid), tid)
    do
      b = take()
      if (b < 0) exit
      cnt = t9_ps_partkey%dir(b)%count
      do st = 0, cnt - 1, VEC
        n = min(cnt - st, VEC)
        call unpack(t9_ps_partkey, b, st, n, s%a)
        k = t9_semi(s%a, n, st, s%pos, s%b)
        if (k == 0) cycle
        call unpack_sel(t9_ps_suppkey, b, s%pos, k, s%c, s%tmp)
        call unpack_sel(t9_ps_cost, b, s%pos, k, s%d, s%tmp)
        do i = 0, k - 1
          call list_push(l1(tid), ior(shiftl(int(s%b(i), int64), 32), int(s%c(i), int64)))
          call list_push(l2(tid), int(s%d(i), int64))
        end do
      end do
    end do
  end subroutine

  subroutine t9_line_task(tid)
    integer, intent(in) :: tid
    integer(int64) :: addr
    integer(int32) :: kp
    type(scratch_t), pointer :: s
    type(t9tuple_t), pointer :: t
    integer(int64) :: b, cost, nation
    integer(int32) :: cnt, st, n, k, i
    s => scratch(tid)%p
    call parts_init(parts(tid), tid, 16_int64)
    do
      b = take()
      if (b < 0) exit
      cnt = t9_l_partkey%dir(b)%count
      do st = 0, cnt - 1, VEC
        n = min(cnt - st, VEC)
        call unpack(t9_l_partkey, b, st, n, s%a)
        k = t9_semi(s%a, n, st, s%pos, s%b)
        if (k == 0) cycle
        call unpack_sel(t9_l_suppkey, b, s%pos, k, s%c, s%tmp)
        call unpack_sel(t9_l_orderkey, b, s%pos, k, s%d, s%tmp)
        call unpack_sel(t9_l_qty, b, s%pos, k, s%e, s%tmp)
        call unpack_sel(t9_l_ext, b, s%pos, k, s%f, s%tmp)
        call unpack_sel(t9_l_disc, b, s%pos, k, s%g, s%tmp)
        do i = 0, k - 1
          cost = t9_ps%cells(map_find(t9_ps, ior(shiftl(int(s%b(i), int64), 32), int(s%c(i), int64))))%val
          nation = t9_supp%cells(map_find(t9_supp, int(s%c(i), int64)))%val
          kp = part_of(hash64(int(s%d(i), int64)))
          PARTS_PUSH(parts(tid), kp, addr)
          call c_f_pointer(ptr(addr), t)
          t%okey = s%d(i)
          t%nation = int(nation, int32)
          t%amount = int(s%f(i), int64) * (100 - s%g(i)) - cost * s%e(i)
        end do
      end do
    end do
    call parts_close(parts(tid))
  end subroutine

  subroutine t9_orders_task(tid)
    integer, intent(in) :: tid
    integer(int64) :: addr
    integer(int32) :: kp
    type(scratch_t), pointer :: s
    type(pair_t), pointer :: t
    integer(int64) :: b
    integer(int32) :: cnt, st, n, i
    s => scratch(tid)%p
    call parts_init(parts2(tid), tid, 8_int64)
    do
      b = take()
      if (b < 0) exit
      cnt = t9_o_orderkey%dir(b)%count
      do st = 0, cnt - 1, VEC
        n = min(cnt - st, VEC)
        call unpack(t9_o_orderkey, b, st, n, s%a)
        call unpack(t9_o_orderdate, b, st, n, s%b)
        call hash_ints(n, s%a, s%h)
        do i = 0, n - 1
          kp = part_of(s%h(i))
          PARTS_PUSH(parts2(tid), kp, addr)
          call c_f_pointer(ptr(addr), t)
          t%key = s%a(i)
          t%val = s%b(i)
        end do
      end do
    end do
    call parts_close(parts2(tid))
  end subroutine

  subroutine t9_join_task(tid)
    integer, intent(in) :: tid
    type(map_t) :: m  ! commande -> rang de son dernier tuple ; chain chaîne les tuples d'une même commande
    type(pchunk_t), pointer :: hdr
    type(t9tuple_t), pointer, contiguous :: tu(:), src(:)
    type(pair_t), pointer, contiguous :: ord(:)
    integer(int32), pointer, contiguous :: chain(:)
    integer(int64) :: k, n, i, ch, c, year
    integer(int32) :: j, q
    integer :: t
    logical :: fresh
    call map_init(t9_agg(tid), tid, 1024_int64)
    do
      k = take()
      if (k < 0) exit
      n = parts_count(int(k, int32))
      if (n == 0) cycle
      call c_f_pointer(ptr(arena_alloc(arena(tid), n * 16)), src, [n])
      tu(0:) => src
      call c_f_pointer(ptr(arena_alloc(arena(tid), n * 4)), chain, [n])
      chain(0:) => chain
      call map_init(m, tid, pow2_for(n))
      i = 0
      do t = 0, NT - 1
        ch = parts(t)%head(k)
        do while (ch /= 0)
          call c_f_pointer(ptr(ch), hdr)
          call c_f_pointer(ptr(ch + 64), src, [hdr%used / 16])
          do j = 1, hdr%used / 16
            c = map_upsert(m, int(src(j)%okey, int64), fresh)
            tu(i) = src(j)
            if (fresh) then
              chain(i) = -1
            else
              chain(i) = int(m%cells(c)%val, int32)
            end if
            m%cells(c)%val = i
            i = i + 1
          end do
          ch = hdr%next
        end do
      end do
      do t = 0, NT - 1
        ch = parts2(t)%head(k)
        do while (ch /= 0)
          call c_f_pointer(ptr(ch), hdr)
          call c_f_pointer(ptr(ch + 64), ord, [hdr%used / 8])
          do j = 1, hdr%used / 8
            c = map_find(m, int(ord(j)%key, int64))
            if (c < 0) cycle
            year = year_of(ord(j)%val)
            q = int(m%cells(c)%val, int32)
            do while (q >= 0)
              c = map_upsert(t9_agg(tid), ior(shiftl(int(tu(q)%nation, int64), 16), year), fresh)
              t9_agg(tid)%cells(c)%val = t9_agg(tid)%cells(c)%val + tu(q)%amount
              q = chain(q)
            end do
          end do
          ch = hdr%next
        end do
      end do
    end do
  end subroutine

  subroutine t9_open()
    t9_p_partkey = col_open('part', 'p_partkey')
    t9_p_name = col_open('part', 'p_name')
    t9_ps_partkey = col_open('partsupp', 'ps_partkey')
    t9_ps_suppkey = col_open('partsupp', 'ps_suppkey')
    t9_ps_cost = col_open('partsupp', 'ps_supplycost')
    t9_s_suppkey = col_open('supplier', 's_suppkey')
    t9_s_nationkey = col_open('supplier', 's_nationkey')
    t9_n_nationkey = col_open('nation', 'n_nationkey')
    t9_n_name = col_open('nation', 'n_name')
    t9_l_partkey = col_open('lineitem', 'l_partkey')
    t9_l_suppkey = col_open('lineitem', 'l_suppkey')
    t9_l_orderkey = col_open('lineitem', 'l_orderkey')
    t9_l_qty = col_open('lineitem', 'l_quantity')
    t9_l_ext = col_open('lineitem', 'l_extendedprice')
    t9_l_disc = col_open('lineitem', 'l_discount')
    t9_o_orderkey = col_open('orders', 'o_orderkey')
    t9_o_orderdate = col_open('orders', 'o_orderdate')
  end subroutine

  ! Ordre des lignes de T9 : nom de la nation, puis année décroissante.
  function t9_before(a, b) result(yes)
    type(t9row_t), intent(in) :: a, b
    logical :: yes
    integer(int32) :: c
    c = cmp_bytes(t9_n_name%aux, a%name, b%name, min(a%len, b%len))
    if (c /= 0) then
      yes = c < 0
    else if (a%len /= b%len) then
      yes = a%len < b%len
    else
      yes = a%year > b%year
    end if
  end function

  subroutine t9_run()
    type(scratch_t), pointer :: s
    type(map_t) :: total, nat
    type(t9row_t), pointer, contiguous :: rows(:)
    type(t9row_t) :: row
    integer(int64) :: n, i, j, c, b, nr
    integer(int32) :: cnt, st, m, q
    integer :: t
    logical :: fresh
    s => scratch(0)%p
    call counter_set(t9_p_name%nblocks)
    call run(t9_part_task)
    n = 0
    do t = 0, NT - 1
      n = n + l1(t)%n
    end do
    call map_init(t9_part, 0, pow2_for(n))
    call bloom_init(t9_fpart, 0, n)
    do t = 0, NT - 1
      do i = 0, l1(t)%n - 1
        c = map_upsert(t9_part, l1(t)%v(i), fresh)
        call bloom_add(t9_fpart, hash64(l1(t)%v(i)))
      end do
    end do
    call counter_set(t9_ps_partkey%nblocks)
    call run(t9_ps_task)
    n = 0
    do t = 0, NT - 1
      n = n + l1(t)%n
    end do
    call map_init(t9_ps, 0, pow2_for(n))
    do t = 0, NT - 1
      do i = 0, l1(t)%n - 1
        c = map_upsert(t9_ps, l1(t)%v(i), fresh)
        t9_ps%cells(c)%val = l2(t)%v(i)
      end do
    end do
    call map_init(t9_supp, 0, pow2_for(t9_s_suppkey%nrows))
    do b = 0, t9_s_suppkey%nblocks - 1
      cnt = t9_s_suppkey%dir(b)%count
      do st = 0, cnt - 1, VEC
        m = min(cnt - st, VEC)
        call unpack(t9_s_suppkey, b, st, m, s%a)
        call unpack(t9_s_nationkey, b, st, m, s%b)
        do q = 0, m - 1
          c = map_upsert(t9_supp, int(s%a(q), int64), fresh)
          t9_supp%cells(c)%val = s%b(q)
        end do
      end do
    end do
    call counter_set(t9_l_partkey%nblocks)
    call run(t9_line_task)
    call counter_set(t9_o_orderkey%nblocks)
    call run(t9_orders_task)
    call counter_set(int(NPART, int64))
    call run(t9_join_task)
    ! fusion ; nation -> nom ; tri par nom puis année décroissante
    call map_init(total, 0, 1024_int64)
    do t = 0, NT - 1
      do j = 0, t9_agg(t)%mask
        if (t9_agg(t)%cells(j)%key /= -1) then
          c = map_upsert(total, t9_agg(t)%cells(j)%key, fresh)
          total%cells(c)%val = total%cells(c)%val + t9_agg(t)%cells(j)%val
        end if
      end do
    end do
    call map_init(nat, 0, 64_int64)
    call unpack(t9_n_nationkey, 0_int64, 0, int(t9_n_nationkey%nrows, int32), s%a)
    call unpack(t9_n_name, 0_int64, 0, int(t9_n_name%nrows, int32), s%b)
    do q = 0, int(t9_n_nationkey%nrows, int32) - 1
      c = map_upsert(nat, int(s%a(q), int64), fresh)
      nat%cells(c)%val = s%b(q)
    end do
    call c_f_pointer(ptr(arena_alloc(arena(0), (total%count + 1) * 32)), rows, [total%count + 1])
    nr = 0
    do j = 0, total%mask
      if (total%cells(j)%key /= -1) then
        c = map_find(nat, shiftr(total%cells(j)%key, 16))
        call dict_entry(t9_n_name, int(nat%cells(c)%val, int32), row%name, row%len)
        row%year = iand(total%cells(j)%key, 65535_int64)
        row%total = total%cells(j)%val
        i = nr  ! tri par insertion : quelques centaines de lignes
        do while (i > 0)
          if (.not. t9_before(row, rows(i))) exit
          rows(i + 1) = rows(i)
          i = i - 1
        end do
        rows(i + 1) = row
        nr = nr + 1
      end if
    end do
    do i = 1, nr
      call out_bytes(t9_n_name%aux, rows(i)%name, rows(i)%len)
      call out_str('|')
      call out_int(rows(i)%year)
      call out_str('|')
      call out_int(rows(i)%total)
      call out_str(new_line('a'))
    end do
  end subroutine

  ! ============================================================================================== T18 (TPC-H Q18)
  subroutine t18_scatter_task(tid)  ! lineitem réparti par commande
    integer, intent(in) :: tid
    integer(int64) :: addr
    integer(int32) :: kp
    type(scratch_t), pointer :: s
    type(pair_t), pointer :: t
    integer(int64) :: b
    integer(int32) :: cnt, st, n, i
    s => scratch(tid)%p
    call parts_init(parts(tid), tid, 8_int64)
    do
      b = take()
      if (b < 0) exit
      cnt = t18_l_orderkey%dir(b)%count
      do st = 0, cnt - 1, VEC
        n = min(cnt - st, VEC)
        call unpack(t18_l_orderkey, b, st, n, s%a)
        call unpack(t18_l_qty, b, st, n, s%b)
        call hash_ints(n, s%a, s%h)
        do i = 0, n - 1
          kp = part_of(s%h(i))
          PARTS_PUSH(parts(tid), kp, addr)
          call c_f_pointer(ptr(addr), t)
          t%key = s%a(i)
          t%val = s%b(i)
        end do
      end do
    end do
    call parts_close(parts(tid))
  end subroutine

  subroutine t18_agg_task(tid)  ! une partition : somme par commande ; garde celles de plus de 300 unités
    integer, intent(in) :: tid
    type(map_t) :: m
    type(pchunk_t), pointer :: hdr
    type(pair_t), pointer, contiguous :: tu(:)
    integer(int64) :: k, ch, c, j
    integer(int32) :: q
    integer :: t
    logical :: fresh
    call list_init(l1(tid), tid)
    do
      k = take()
      if (k < 0) exit
      call map_init(m, tid, pow2_start(parts_count(int(k, int32))))
      do t = 0, NT - 1
        ch = parts(t)%head(k)
        do while (ch /= 0)
          call c_f_pointer(ptr(ch), hdr)
          call c_f_pointer(ptr(ch + 64), tu, [hdr%used / 8])
          do q = 1, hdr%used / 8
            c = map_upsert(m, int(tu(q)%key, int64), fresh)
            m%cells(c)%val = m%cells(c)%val + tu(q)%val
          end do
          ch = hdr%next
        end do
      end do
      do j = 0, m%mask
        if (m%cells(j)%key /= -1 .and. m%cells(j)%val > 30000) call list_push(l1(tid), m%cells(j)%key)
      end do
    end do
  end subroutine

  ! Positions (dans le bloc) et clés des lignes d'un vecteur dont la clé est dans la table, derrière son filtre.
  function semi(f, m, key, n, st, pos, out) result(k)
    type(bloom_t), intent(in) :: f
    type(map_t), intent(in) :: m
    integer(int32), intent(in) :: key(0:*), n, st
    integer(int32), intent(out) :: pos(0:*), out(0:*)
    integer(int32) :: k, i
    integer(int64) :: h
    k = 0
    do i = 0, n - 1
      h = hash64(int(key(i), int64))
      if (bloom_test(f, h)) then
        if (map_find_h(m, int(key(i), int64), h) >= 0) then
          pos(k) = st + i
          out(k) = key(i)
          k = k + 1
        end if
      end if
    end do
  end function

  subroutine t18_orders_task(tid)  ! commandes retenues : client, date, prix
    integer, intent(in) :: tid
    type(scratch_t), pointer :: s
    integer(int64) :: b
    integer(int32) :: cnt, st, n, k, i
    s => scratch(tid)%p
    call list_init(l1(tid), tid)
    call list_init(l2(tid), tid)
    call list_init(l3(tid), tid)
    call list_init(l4(tid), tid)
    do
      b = take()
      if (b < 0) exit
      cnt = t18_o_orderkey%dir(b)%count
      do st = 0, cnt - 1, VEC
        n = min(cnt - st, VEC)
        call unpack(t18_o_orderkey, b, st, n, s%a)
        k = semi(t18_fbig, t18_big, s%a, n, st, s%pos, s%b)
        if (k == 0) cycle
        call unpack_sel(t18_o_custkey, b, s%pos, k, s%c, s%tmp)
        call unpack_sel(t18_o_orderdate, b, s%pos, k, s%d, s%tmp)
        call unpack_sel(t18_o_totalprice, b, s%pos, k, s%e, s%tmp)
        do i = 0, k - 1
          call list_push(l1(tid), int(s%b(i), int64))
          call list_push(l2(tid), int(s%c(i), int64))
          call list_push(l3(tid), int(s%d(i), int64))
          call list_push(l4(tid), int(s%e(i), int64))
        end do
      end do
    end do
  end subroutine

  subroutine t18_cust_task(tid)  ! clients de ces commandes : position et longueur de leur nom
    integer, intent(in) :: tid
    type(scratch_t), pointer :: s
    integer(int64) :: b, pos, h
    integer(int32) :: cnt, st, n, i
    s => scratch(tid)%p
    call list_init(l1(tid), tid)
    call list_init(l2(tid), tid)
    call list_init(l3(tid), tid)
    do
      b = take()
      if (b < 0) exit
      cnt = t18_c_custkey%dir(b)%count
      pos = t18_c_name%dir(b)%aux_off
      do st = 0, cnt - 1, VEC
        n = min(cnt - st, VEC)
        call unpack(t18_c_custkey, b, st, n, s%a)
        call unpack(t18_c_name, b, st, n, s%b)
        do i = 0, n - 1
          h = hash64(int(s%a(i), int64))
          if (bloom_test(t18_fcust, h)) then
            if (map_find_h(t18_cust, int(s%a(i), int64), h) >= 0) then
              call list_push(l1(tid), int(s%a(i), int64))
              call list_push(l2(tid), pos)
              call list_push(l3(tid), int(s%b(i), int64))
            end if
          end if
          pos = pos + s%b(i)
        end do
      end do
    end do
  end subroutine

  subroutine t18_sum_task(tid)  ! lineitem des commandes retenues : somme des quantités
    integer, intent(in) :: tid
    type(scratch_t), pointer :: s
    integer(int64) :: b, c
    integer(int32) :: cnt, st, n, k, i
    logical :: fresh
    s => scratch(tid)%p
    call map_init(t18_sums(tid), tid, 1024_int64)
    do
      b = take()
      if (b < 0) exit
      cnt = t18_l_orderkey%dir(b)%count
      do st = 0, cnt - 1, VEC
        n = min(cnt - st, VEC)
        call unpack(t18_l_orderkey, b, st, n, s%a)
        k = semi(t18_fbig, t18_big, s%a, n, st, s%pos, s%b)
        if (k == 0) cycle
        call unpack_sel(t18_l_qty, b, s%pos, k, s%c, s%tmp)
        do i = 0, k - 1
          c = map_upsert(t18_sums(tid), int(s%b(i), int64), fresh)
          t18_sums(tid)%cells(c)%val = t18_sums(tid)%cells(c)%val + s%c(i)
        end do
      end do
    end do
  end subroutine

  subroutine t18_open()
    t18_l_orderkey = col_open('lineitem', 'l_orderkey')
    t18_l_qty = col_open('lineitem', 'l_quantity')
    t18_o_orderkey = col_open('orders', 'o_orderkey')
    t18_o_custkey = col_open('orders', 'o_custkey')
    t18_o_orderdate = col_open('orders', 'o_orderdate')
    t18_o_totalprice = col_open('orders', 'o_totalprice')
    t18_c_custkey = col_open('customer', 'c_custkey')
    t18_c_name = col_open('customer', 'c_name')
  end subroutine

  pure function t18_before(a, b) result(yes)  ! prix décroissant, date, commande
    type(t18row_t), intent(in) :: a, b
    logical :: yes
    if (a%price /= b%price) then
      yes = a%price > b%price
    else if (a%date /= b%date) then
      yes = a%date < b%date
    else
      yes = a%okey < b%okey
    end if
  end function

  subroutine t18_run()
    type(t18row_t), pointer, contiguous :: rows(:)
    type(t18row_t) :: row
    type(map_t) :: name  ! client -> rang dans les listes des fils
    type(list_t) :: pos, lens
    integer(int64) :: n, i, j, c, nr
    integer :: t
    logical :: fresh
    ! 1. et 2. agrégation de lineitem par commande ; 3. commandes de plus de 300 unités
    call counter_set(t18_l_orderkey%nblocks)
    call run(t18_scatter_task)
    call counter_set(int(NPART, int64))
    call run(t18_agg_task)
    n = 0
    do t = 0, NT - 1
      n = n + l1(t)%n
    end do
    call map_init(t18_big, 0, pow2_for(n))
    call bloom_init(t18_fbig, 0, n)
    do t = 0, NT - 1
      do i = 0, l1(t)%n - 1
        c = map_upsert(t18_big, l1(t)%v(i), fresh)
        call bloom_add(t18_fbig, hash64(l1(t)%v(i)))
      end do
    end do
    ! 4. leurs lignes dans orders
    call counter_set(t18_o_orderkey%nblocks)
    call run(t18_orders_task)
    call c_f_pointer(ptr(arena_alloc(arena(0), (n + 1) * 56)), rows, [n + 1])
    nr = 0
    call map_init(t18_cust, 0, pow2_for(n))
    call bloom_init(t18_fcust, 0, n)
    do t = 0, NT - 1
      do i = 0, l1(t)%n - 1
        nr = nr + 1
        rows(nr) = t18row_t(l1(t)%v(i), l2(t)%v(i), l3(t)%v(i), l4(t)%v(i), 0_int64, 0_int64, 0, 0)
        c = map_upsert(t18_cust, l2(t)%v(i), fresh)
        call bloom_add(t18_fcust, hash64(l2(t)%v(i)))
      end do
    end do
    ! 5. leurs clients ; 6. leurs lignes dans lineitem
    call counter_set(t18_c_custkey%nblocks)
    call run(t18_cust_task)
    call map_init(name, 0, pow2_for(n))
    call list_init(pos, 0)
    call list_init(lens, 0)
    do t = 0, NT - 1
      do i = 0, l1(t)%n - 1
        c = map_upsert(name, l1(t)%v(i), fresh)
        name%cells(c)%val = pos%n
        call list_push(pos, l2(t)%v(i))
        call list_push(lens, l3(t)%v(i))
      end do
    end do
    call counter_set(t18_l_orderkey%nblocks)
    call run(t18_sum_task)
    do i = 1, nr
      do t = 0, NT - 1
        c = map_find(t18_sums(t), rows(i)%okey)
        if (c >= 0) rows(i)%total = rows(i)%total + t18_sums(t)%cells(c)%val
      end do
      j = name%cells(map_find(name, rows(i)%cust))%val
      rows(i)%name = pos%v(j)
      rows(i)%len = int(lens%v(j), int32)
    end do
    do i = 2, nr  ! tri par insertion : quelques centaines de lignes
      row = rows(i)
      j = i - 1
      do while (j > 0)
        if (.not. t18_before(row, rows(j))) exit
        rows(j + 1) = rows(j)
        j = j - 1
      end do
      rows(j + 1) = row
    end do
    do i = 1, min(nr, 100_int64)
      call out_bytes(t18_c_name%aux, rows(i)%name, rows(i)%len)
      call out_str('|')
      call out_int(rows(i)%cust)
      call out_str('|')
      call out_int(rows(i)%okey)
      call out_str('|')
      call out_int(rows(i)%date)
      call out_str('|')
      call out_int(rows(i)%price)
      call out_str('|')
      call out_int(rows(i)%total)
      call out_str(new_line('a'))
    end do
  end subroutine

  ! ============================================================================================== TS (tri de orders)
  ! Ordre : prix décroissant, date, clé de commande. Tuple de 16 octets : clé de tri (écart au prix maximal sur les
  ! bits hauts, date sur les 16 bits bas), puis clé de commande.
  subroutine ts_scatter_task(tid)  ! tuples répartis par plages de prix
    integer, intent(in) :: tid
    integer(int64) :: addr
    integer(int32) :: kp
    type(scratch_t), pointer :: s
    type(tstuple_t), pointer :: t
    integer(int64) :: b
    integer(int32) :: cnt, st, n, i
    s => scratch(tid)%p
    call parts_init(parts(tid), tid, 16_int64)
    do
      b = take()
      if (b < 0) exit
      cnt = ts_price%dir(b)%count
      do st = 0, cnt - 1, VEC
        n = min(cnt - st, VEC)
        call unpack(ts_price, b, st, n, s%a)
        call unpack(ts_date, b, st, n, s%b)
        call unpack(ts_okey, b, st, n, s%c)
        do i = 0, n - 1
          s%x(i) = ts_pmax - s%a(i)
        end do
        do i = 0, n - 1
          kp = int(shiftr(s%x(i), ts_shift), int32)
          PARTS_PUSH(parts(tid), kp, addr)
          call c_f_pointer(ptr(addr), t)
          t%key = ior(shiftl(s%x(i), 16), int(s%b(i), int64))
          t%okey = s%c(i)
        end do
      end do
    end do
    call parts_close(parts(tid))
  end subroutine

  pure logical function ts_less(a, b)
    type(tstuple_t), intent(in) :: a, b
    ts_less = a%key < b%key .or. (a%key == b%key .and. a%okey < b%okey)
  end function

  ! Tri d'une partition (SPEC 4.8), écrit pour le tuple de TS : le langage n'a pas de généricité.
  recursive subroutine ts_sort(a, count)
    type(tstuple_t), intent(inout) :: a(0:*)
    integer(int64), intent(in) :: count
    type(tstuple_t) :: x, pivot
    integer(int64) :: lo, n, m, l, i, j, left
    lo = 0
    n = count
    do while (n > 24)
      m = lo + n / 2
      l = lo + n - 1
      if (ts_less(a(m), a(lo))) then
        x = a(lo); a(lo) = a(m); a(m) = x
      end if
      if (ts_less(a(l), a(lo))) then
        x = a(lo); a(lo) = a(l); a(l) = x
      end if
      if (ts_less(a(l), a(m))) then
        x = a(m); a(m) = a(l); a(l) = x
      end if
      pivot = a(m)
      i = lo
      j = l
      do
        do
          i = i + 1
          if (.not. ts_less(a(i), pivot)) exit
        end do
        do
          j = j - 1
          if (.not. ts_less(pivot, a(j))) exit
        end do
        if (i >= j) exit
        x = a(i); a(i) = a(j); a(j) = x
      end do
      left = j + 1 - lo  ! les left premiers tuples sont avant le pivot ou égaux, les autres après ou égaux
      if (left < n - left) then
        call ts_sort(a(lo), left)
        lo = lo + left
        n = n - left
      else
        call ts_sort(a(lo + left), n - left)
        n = left
      end if
    end do
    do i = lo + 1, lo + n - 1
      x = a(i)
      j = i
      do while (j > lo)
        if (.not. ts_less(x, a(j - 1))) exit
        a(j) = a(j - 1)
        j = j - 1
      end do
      a(j) = x
    end do
  end subroutine

  subroutine ts_sort_task(tid)  ! une partition : recopiée, triée, puis parcourue avec le rang de chaque ligne
    integer, intent(in) :: tid
    type(pchunk_t), pointer :: hdr
    type(tstuple_t), pointer, contiguous :: src(:), tu(:)
    integer(int64), pointer, contiguous :: v(:), sum(:), lkey(:), lokey(:)
    integer(int64) :: k, n, ch, i, r, b
    integer(int32) :: q
    integer :: t
    call c_f_pointer(ptr(arena_alloc(arena(tid), ts_nblocks * 8)), v, [ts_nblocks])
    sum(0:) => v
    call c_f_pointer(ptr(arena_alloc(arena(tid), ts_nblocks * 8)), v, [ts_nblocks])
    lkey(0:) => v
    call c_f_pointer(ptr(arena_alloc(arena(tid), ts_nblocks * 8)), v, [ts_nblocks])
    lokey(0:) => v
    ts_out(tid)%sum => sum
    ts_out(tid)%lkey => lkey
    ts_out(tid)%lokey => lokey
    sum = 0
    lokey = -1
    do
      k = take()
      if (k < 0) exit
      n = parts_count(int(k, int32))
      if (n == 0) cycle
      call c_f_pointer(ptr(arena_alloc(arena(tid), n * 16)), tu, [n])
      i = 0
      do t = 0, NT - 1
        ch = parts(t)%head(k)
        do while (ch /= 0)
          call c_f_pointer(ptr(ch), hdr)
          call c_f_pointer(ptr(ch + 64), src, [hdr%used / 16])
          do q = 1, hdr%used / 16
            i = i + 1
            tu(i) = src(q)
          end do
          ch = hdr%next
        end do
      end do
      call ts_sort(tu, n)
      r = ts_base(k)  ! rang de la ligne qui précède la partition
      do i = 1, n
        r = r + 1
        b = (r - 1) / TS_RANKS
        sum(b) = sum(b) + r * mod(tu(i)%okey, 1000_int64)
        if (mod(r, TS_RANKS) == 0 .or. r == ts_total) then
          lkey(b) = tu(i)%key
          lokey(b) = tu(i)%okey
        end if
      end do
    end do
  end subroutine

  subroutine ts_open()
    integer(int64) :: b, pmin
    ts_price = col_open('orders', 'o_totalprice')
    ts_date = col_open('orders', 'o_orderdate')
    ts_okey = col_open('orders', 'o_orderkey')
    pmin = huge(pmin)
    ts_pmax = -huge(pmin)
    do b = 0, ts_price%nblocks - 1  ! bornes du prix : cartes de zones
      pmin = min(pmin, ts_price%dir(b)%lo)
      ts_pmax = max(ts_pmax, ts_price%dir(b)%hi)
    end do
    ts_total = ts_price%nrows
    ts_nblocks = (ts_total + TS_RANKS - 1) / TS_RANKS
    ts_shift = 0
    do while (shiftr(ts_pmax - pmin, ts_shift) >= NPART)
      ts_shift = ts_shift + 1
    end do
  end subroutine

  subroutine ts_run()
    integer(int64) :: rank, b, total, key, okey
    integer(int32) :: k
    integer :: t
    call counter_set(ts_price%nblocks)
    call run(ts_scatter_task)
    rank = 0
    do k = 0, NPART - 1
      ts_base(k) = rank
      rank = rank + parts_count(k)
    end do
    call counter_set(int(NPART, int64))
    call run(ts_sort_task)
    do b = 0, ts_nblocks - 1
      total = 0
      key = 0
      okey = -1
      do t = 0, NT - 1
        total = total + ts_out(t)%sum(b)
        if (ts_out(t)%lokey(b) >= 0) then
          key = ts_out(t)%lkey(b)
          okey = ts_out(t)%lokey(b)
        end if
      end do
      call out_int(min((b + 1) * TS_RANKS, ts_total))
      call out_str('|')
      call out_int(okey)
      call out_str('|')
      call out_int(ts_pmax - shiftr(key, 16))
      call out_str('|')
      call out_int(iand(key, 65535_int64))
      call out_str('|')
      call out_int(total)
      call out_str(new_line('a'))
    end do
  end subroutine

  ! ============================================================================================== C4
  subroutine c4_scatter_task(tid)
    integer, intent(in) :: tid
    integer(int64) :: addr
    integer(int32) :: kp
    type(scratch_t), pointer :: s
    integer(int64), pointer :: t
    integer(int64) :: b, off
    integer(int32) :: cnt, st, n, i
    s => scratch(tid)%p
    call parts_init(parts(tid), tid, 8_int64)
    do
      b = take()
      if (b < 0) exit
      cnt = c4_uid%dir(b)%count
      off = c4_uid%dir(b)%data_off / 8  ! 64 bits : valeurs telles quelles
      do st = 0, cnt - 1, VEC
        n = min(cnt - st, VEC)
        call hash_longs(n, c4_uid%words(off + st:), s%h)
        do i = 0, n - 1
          kp = part_of(s%h(i))
          PARTS_PUSH(parts(tid), kp, addr)
          call c_f_pointer(ptr(addr), t)
          t = c4_uid%words(off + st + i)
        end do
      end do
    end do
    call parts_close(parts(tid))
  end subroutine

  subroutine c4_count_task(tid)
    integer, intent(in) :: tid
    type(map_t) :: m
    type(pchunk_t), pointer :: hdr
    integer(int64), pointer, contiguous :: v(:)
    integer(int64) :: k, ch, c, total, minus1
    integer(int32) :: q
    integer :: t
    logical :: fresh
    total = 0
    minus1 = 0
    do
      k = take()
      if (k < 0) exit
      call map_init(m, tid, pow2_start(parts_count(int(k, int32))))
      do t = 0, NT - 1
        ch = parts(t)%head(k)
        do while (ch /= 0)
          call c_f_pointer(ptr(ch), hdr)
          call c_f_pointer(ptr(ch + 64), v, [hdr%used / 8])
          do q = 1, hdr%used / 8
            if (v(q) == -1) then  ! la valeur qui marque les cases vides est comptée à part
              minus1 = 1
            else
              c = map_upsert(m, v(q), fresh)
            end if
          end do
          ch = hdr%next
        end do
      end do
      total = total + m%count
    end do
    c4_count(0, tid) = total
    c4_count(1, tid) = minus1
  end subroutine

  subroutine c4_open()
    c4_uid = col_open('hits', 'UserID')
  end subroutine

  subroutine c4_run()
    integer(int64) :: total, minus1
    integer :: t
    call counter_set(c4_uid%nblocks)
    call run(c4_scatter_task)
    call counter_set(int(NPART, int64))
    call run(c4_count_task)
    total = 0
    minus1 = 0
    do t = 0, NT - 1
      total = total + c4_count(0, t)
      minus1 = ior(minus1, c4_count(1, t))
    end do
    call out_int(total + minus1)
    call out_str(new_line('a'))
  end subroutine

  ! ============================================================================================== agrégations par chaîne
  ! C12, C16, C33, C36 : les lignes retenues sont hachées, réparties, puis agrégées partition par partition ; chaque
  ! fil garde ses dix premiers groupes.
  subroutine hash_strings(k, bytes, sel, x, lens, h)  ! hachage des chaînes retenues
    integer(int32), intent(in) :: k, sel(0:*), lens(0:*)
    character(len=1), intent(in) :: bytes(0:*)
    integer(int64), intent(in) :: x(0:*)
    integer(int64), intent(out) :: h(0:*)
    integer(int32) :: i, j
    do j = 0, k - 1
      i = sel(j)
      h(j) = hash_bytes(bytes, x(i), lens(i))
    end do
  end subroutine

  subroutine mix_uid(k, uid, sel, h)  ! clé faite de l'entier et de la chaîne
    integer(int32), intent(in) :: k, sel(0:*)
    integer(int64), intent(in) :: uid(0:*)
    integer(int64), intent(inout) :: h(0:*)
    integer(int64) :: v
    integer(int32) :: j
    do j = 0, k - 1
      v = hash64(ieor(h(j), uid(sel(j)) * HK2))
      if (v == 0) v = 1
      h(j) = v
    end do
  end subroutine

  subroutine cs_scatter_task(tid)
    integer, intent(in) :: tid
    integer(int64) :: addr
    integer(int32) :: kp
    type(scratch_t), pointer :: s
    type(stuple_t), pointer :: t
    integer(int64) :: b, pos, uoff
    integer(int32) :: cnt, st, n, k, k2, i, j
    logical :: has_uid
    s => scratch(tid)%p
    call parts_init(parts(tid), tid, 32_int64)
    has_uid = cs_mode == 16
    do
      b = take()
      if (b < 0) exit
      cnt = cs_str%dir(b)%count
      if (cs_mode == 36) then  ! cartes de zones : compteur et date
        if (cs_counter%dir(b)%lo > 62 .or. cs_counter%dir(b)%hi < 62 .or. cs_date%dir(b)%hi < cs_lo &
            .or. cs_date%dir(b)%lo > cs_hi) cycle
      end if
      uoff = 0
      if (has_uid) uoff = cs_uid%dir(b)%data_off / 8
      pos = cs_str%dir(b)%aux_off
      do st = 0, cnt - 1, VEC
        n = min(cnt - st, VEC)
        call unpack(cs_str, b, st, n, s%a)  ! longueurs
        do i = 0, n - 1
          s%x(i) = pos
          pos = pos + s%a(i)
        end do
        if (cs_mode == 36) then
          call unpack(cs_counter, b, st, n, s%b)
          k = sel_between(s%b, n, 62, 62, st, s%pos)
          if (k == 0) cycle
          call unpack_sel(cs_date, b, s%pos, k, s%c, s%tmp)
          call unpack_sel(cs_dch, b, s%pos, k, s%d, s%tmp)
          call unpack_sel(cs_refresh, b, s%pos, k, s%e, s%tmp)
          k2 = 0
          do i = 0, k - 1
            j = s%pos(i) - st
            s%sel(k2) = j
            k2 = k2 + int(between(s%c(i), cs_lo, cs_hi) * between(ior(s%d(i), s%e(i)), 0, 0) &
                          * between(s%a(j), 1, INT32_MAX), int32)
          end do
          k = k2
        else if (cs_mode == 12) then
          k = sel_between(s%a, n, 1, INT32_MAX, 0, s%sel)
        else
          do i = 0, n - 1
            s%sel(i) = i
          end do
          k = n
        end if
        call hash_strings(k, cs_str%aux, s%sel, s%x, s%a, s%h)
        if (has_uid) call mix_uid(k, cs_uid%words(uoff + st:), s%sel, s%h)
        do j = 0, k - 1
          i = s%sel(j)
          kp = part_of(s%h(j))
          PARTS_PUSH(parts(tid), kp, addr)
          call c_f_pointer(ptr(addr), t)
          t%hash = s%h(j)
          t%ikey = 0
          if (has_uid) t%ikey = cs_uid%words(uoff + st + i)
          t%ref = s%x(i)
          t%len = s%a(i)
        end do
      end do
    end do
    call parts_close(parts(tid))
  end subroutine

  subroutine cs_add_all(m, bytes, tu, n)  ! les tuples d'un morceau dans la table de la partition
    type(smap_t), intent(inout) :: m
    character(len=1), intent(in) :: bytes(0:*)
    integer(int32), intent(in) :: n
    type(stuple_t), intent(in) :: tu(n)
    integer(int32) :: q
    do q = 1, n
      call smap_add(m, bytes, tu(q)%hash, tu(q)%ikey, tu(q)%ref, tu(q)%len)
    end do
  end subroutine

  subroutine cs_agg_task(tid)
    integer, intent(in) :: tid
    type(smap_t) :: m
    type(top10_t) :: top
    type(pchunk_t), pointer :: hdr
    type(stuple_t), pointer, contiguous :: tu(:)
    integer(int64) :: k, ch, j
    integer :: t
    top%n = 0
    do
      k = take()
      if (k < 0) exit
      call smap_init(m, tid, pow2_start(parts_count(int(k, int32))))
      do t = 0, NT - 1
        ch = parts(t)%head(k)
        do while (ch /= 0)
          call c_f_pointer(ptr(ch), hdr)
          call c_f_pointer(ptr(ch + 64), tu, [hdr%used / 32])
          call cs_add_all(m, cs_str%aux, tu, hdr%used / 32)
          ch = hdr%next
        end do
      end do
      do j = 0, m%mask
        if (m%cells(j)%hash /= 0) call top_add(top, cs_str%aux, &
                                              top_t(m%cells(j)%count, m%cells(j)%len, m%cells(j)%ikey, m%cells(j)%ref))
      end do
    end do
    cs_top(tid) = top
  end subroutine

  subroutine cs_open(mode)
    integer(int32), intent(in) :: mode
    cs_mode = mode
    if (mode == 12 .or. mode == 16) then
      cs_str = col_open('hits', 'SearchPhrase')
    else
      cs_str = col_open('hits', 'URL')
    end if
    if (mode == 16) cs_uid = col_open('hits', 'UserID')
    if (mode == 36) then
      cs_counter = col_open('hits', 'CounterID')
      cs_date = col_open('hits', 'EventDate')
      cs_dch = col_open('hits', 'DontCountHits')
      cs_refresh = col_open('hits', 'IsRefresh')
      cs_lo = days_from_civil(2013, 7, 1)
      cs_hi = days_from_civil(2013, 7, 31)
    end if
  end subroutine

  subroutine cs_run()
    type(top10_t) :: best
    integer :: t, i
    call counter_set(cs_str%nblocks)
    call run(cs_scatter_task)
    call counter_set(int(NPART, int64))
    call run(cs_agg_task)
    best%n = 0
    do t = 0, NT - 1
      do i = 0, cs_top(t)%n - 1
        call top_add(best, cs_str%aux, cs_top(t)%t(i))
      end do
    end do
    do i = 0, best%n - 1
      if (cs_mode == 16) then
        call out_int(best%t(i)%ikey)
        call out_str('|')
      end if
      call out_bytes(cs_str%aux, best%t(i)%ref, best%t(i)%len)
      call out_str('|')
      call out_int(int(best%t(i)%count, int64))
      call out_str(new_line('a'))
    end do
  end subroutine

  ! ============================================================================================== C20
  subroutine c20_task(tid)
    integer, intent(in) :: tid
    type(scratch_t), pointer :: s
    integer(int64) :: b, nbytes, total
    s => scratch(tid)%p
    total = 0
    do
      b = take()
      if (b < 0) exit
      nbytes = block_lengths(c20_url, b, s%lens)
      total = total + search_block(c20_url%aux(c20_url%dir(b)%aux_off:), nbytes, s%lens, 'google', 6, s%rows)
    end do
    c20_count(0, tid) = total
  end subroutine

  subroutine c20_open()
    c20_url = col_open('hits', 'URL')
  end subroutine

  subroutine c20_run()
    integer(int64) :: total
    integer :: t
    call counter_set(c20_url%nblocks)
    call run(c20_task)
    total = 0
    do t = 0, NT - 1
      total = total + c20_count(0, t)
    end do
    call out_int(total)
    call out_str(new_line('a'))
  end subroutine

  ! ============================================================================================== VK
  ! Les dix plus proches voisins de chaque vecteur de requête, en distance euclidienne au carré, par parcours exhaustif
  ! de la base. Par tranche de VK_TILE vecteurs de base : leurs normes, la tranche transposée (SPEC, 4.9), puis, pour
  ! VK_FRONT requêtes à la fois, leurs distances aux vecteurs de la tranche (norme de la requête + norme du vecteur -
  ! 2 x produit). Chaque fil garde, par requête, ses dix meilleurs dans un tableau trié par (distance, identifiant).

  ! Produit scalaire de deux vecteurs de VK, en simple précision ; il sert aux normes. Seize voies : la composante k
  ! va à l'accumulateur k mod 16 ; puis réduction par moitiés. Les opérations sur des sections de tableaux sont la
  ! forme que le compilateur vectorise sans avoir le droit de réordonner des additions flottantes.
  pure function dot(a, b) result(r)
    real(real32), intent(in) :: a(0:VK_DIM - 1), b(0:VK_DIM - 1)
    real(real32) :: r, s(0:15), t(0:7), u(0:3)
    integer :: k
    s = 0
    do k = 0, VK_DIM - 1, 16
      s = s + a(k:k + 15) * b(k:k + 15)
    end do
    t = s(0:7) + s(8:15)
    u = t(0:3) + t(4:7)
    r = (u(0) + u(2)) + (u(1) + u(3))
  end function

  pure logical function near_before(d, id, x)
    real(real32), intent(in) :: d
    integer(int32), intent(in) :: id
    type(near_t), intent(in) :: x
    near_before = d < x%d .or. (d == x%d .and. id < x%id)
  end function

  pure subroutine near_insert(b, d, id)
    type(near_t), intent(inout) :: b(0:VK_K - 1)
    real(real32), intent(in) :: d
    integer(int32), intent(in) :: id
    integer :: j
    j = VK_K - 1
    do while (j > 0)
      if (.not. near_before(d, id, b(j - 1))) exit
      b(j) = b(j - 1)
      j = j - 1
    end do
    b(j) = near_t(d, id)
  end subroutine

  subroutine vk_open()
    real(real32), pointer :: fv(:, :), fq(:)
    type(near_t), pointer :: nb(:, :, :)
    vk_base = col_open('base', 'vec')
    vk_query = col_open('query', 'vec')
    if (vk_base%genre /= 3 .or. vk_query%genre /= 3 .or. vk_base%aux_count /= VK_DIM .or. vk_query%aux_count /= VK_DIM) &
      call die('vecteurs')
    vk_nq = int(vk_query%nrows, int32)
    call c_f_pointer(c_loc(vk_base%words(0)), fv, [int(VK_DIM, int64), vk_base%nrows])
    vk_bv(0:, 0:) => fv
    call c_f_pointer(c_loc(vk_query%words(0)), fv, [int(VK_DIM, int64), vk_query%nrows])
    vk_qv(0:, 0:) => fv
    call c_f_pointer(ptr(huge_alloc(4_int64 * vk_nq)), fq, [vk_nq])
    vk_qn(0:) => fq
    call c_f_pointer(ptr(huge_alloc(8_int64 * VK_K * vk_nq * NT)), nb, [VK_K, vk_nq, NT])
    vk_best(0:, 0:, 0:) => nb
  end subroutine

  ! Tranche transposée : t(j, k) est la composante k du vecteur j ; une colonne de t porte donc une même composante
  ! des VK_TILE vecteurs, une tranche incomplète complétée par des zéros. La copie va composante par composante. Les
  ! vecteurs sont lus à la suite (v), et ceux d'une tranche complète par une table de rangs (at) : écrite avec un pas
  ! constant, la boucle reste scalaire, huit instructions par valeur ; par la table, le compilateur groupe les
  ! lectures, huit valeurs à la fois (docs/V7.md, 52).
  subroutine vk_transpose(v, n, t)
    !GCC$ ATTRIBUTES noinline :: vk_transpose
    integer(int32), intent(in) :: n
    real(real32), intent(in) :: v(0:VK_DIM * n - 1)
    real(real32), intent(out) :: t(0:VK_TILE - 1, 0:VK_DIM - 1)
    integer(int32) :: j, k
    integer(int32), parameter :: at(0:VK_TILE - 1) = [(j * VK_DIM, j = 0, VK_TILE - 1)]  ! rang du vecteur j
    if (n == VK_TILE) then
      do k = 0, VK_DIM - 1
        do j = 0, VK_TILE - 1
          t(j, k) = v(at(j) + k)
        end do
      end do
      return
    end if
    do k = 0, VK_DIM - 1
      do j = 0, n - 1
        t(j, k) = v(j * VK_DIM + k)
      end do
      t(n:, k) = 0
    end do
  end subroutine

  ! Distances d'une requête, puis de deux menées de front, aux VK_TILE vecteurs de la tranche : la composante k de la
  ! requête multiplie la colonne k de t, et VK_TILE accumulateurs portent les produits scalaires, sans voies ni
  ! réduction ; chaque instruction sur une colonne se vectorise sans réordonner un seul calcul. À deux requêtes,
  ! chaque colonne sert les deux. Les arguments muets d'un sous-programme ne se recouvrent pas, par la règle du
  ! langage, tant qu'il n'est pas intégré à son appelant (noinline).
  subroutine vk_one(t, q, norm, qn, dist)
    !GCC$ ATTRIBUTES noinline :: vk_one
    real(real32), intent(in) :: t(0:VK_TILE - 1, 0:VK_DIM - 1), q(0:VK_DIM - 1), norm(0:VK_TILE - 1), qn
    real(real32), intent(out) :: dist(0:VK_TILE - 1)
    real(real32) :: a(0:VK_TILE - 1)
    integer(int32) :: k
    a = 0
    do k = 0, VK_DIM - 1
      a = a + q(k) * t(:, k)
    end do
    dist = qn + norm - 2.0_real32 * a
  end subroutine

  subroutine vk_many(t, q, norm, qn, dist)  ! le langage ne distingue pas la casse : vk_front serait VK_FRONT
    !GCC$ ATTRIBUTES noinline :: vk_many
    real(real32), intent(in) :: t(0:VK_TILE - 1, 0:VK_DIM - 1), q(0:VK_DIM - 1, 0:VK_FRONT - 1)
    real(real32), intent(in) :: norm(0:VK_TILE - 1), qn(0:VK_FRONT - 1)
    real(real32), intent(out) :: dist(0:VK_TILE - 1, 0:VK_FRONT - 1)
    real(real32) :: a(0:VK_TILE - 1), b(0:VK_TILE - 1)
    integer(int32) :: k
    a = 0
    b = 0
    do k = 0, VK_DIM - 1
      a = a + q(k, 0) * t(:, k)
      b = b + q(k, 1) * t(:, k)
    end do
    dist(:, 0) = qn(0) + norm - 2.0_real32 * a
    dist(:, 1) = qn(1) + norm - 2.0_real32 * b
  end subroutine

  ! Les distances d'une requête aux n vecteurs d'une tranche, dont le premier a l'identifiant id, devant ses dix
  ! meilleurs. Si toutes dépassent celle du dixième, rien à faire : un compte le dit. Sinon elles sont présentées dans
  ! l'ordre des identifiants, comme si les vecteurs étaient venus un par un.
  subroutine vk_offer(dist, n, id, b)
    integer(int32), intent(in) :: n, id
    real(real32), intent(in) :: dist(0:VK_TILE - 1)
    type(near_t), intent(inout) :: b(0:VK_K - 1)
    integer(int32) :: i
    if (count(dist <= b(VK_K - 1)%d) == 0) return
    do i = 0, n - 1
      if (near_before(dist(i), id + i, b(VK_K - 1))) call near_insert(b, dist(i), id + i)
    end do
  end subroutine

  subroutine vk_task(tid)
    integer, intent(in) :: tid
    real(real32), pointer, contiguous :: norm(:), tile(:, :), dist(:, :)
    integer(int64) :: m, row
    integer(int32) :: n, t, tn, q, i, z, id
    call c_f_pointer(ptr(arena_alloc(arena(tid), 4_int64 * VK_TILE)), norm, [VK_TILE])
    call c_f_pointer(ptr(arena_alloc(arena(tid), 4_int64 * VK_TILE * VK_DIM)), tile, [VK_TILE, VK_DIM])  ! 32 Kio
    call c_f_pointer(ptr(arena_alloc(arena(tid), 4_int64 * VK_TILE * VK_FRONT)), dist, [VK_TILE, VK_FRONT])
    vk_best(:, :, tid) = near_t(huge(0.0_real32), INT32_MAX)
    do
      m = take()
      if (m < 0) exit
      row = m * VEC
      n = int(min(vk_base%nrows - row, int(VEC, int64)), int32)
      do t = 0, n - 1, VK_TILE  ! tranche de vecteurs qui tient dans le cache de premier niveau
        tn = min(VK_TILE, n - t)
        id = int(row + t, int32)
        do i = 0, tn - 1  ! normes : chaque vecteur avec lui-même ; une tranche incomplète : celles des zéros
          norm(i + 1) = dot(vk_bv(:, row + t + i), vk_bv(:, row + t + i))
        end do
        norm(tn + 1:) = 0
        call vk_transpose(vk_bv(:, row + t:row + t + tn - 1), tn, tile)
        do q = 0, vk_nq - VK_FRONT, VK_FRONT
          call vk_many(tile, vk_qv(:, q:q + VK_FRONT - 1), norm, vk_qn(q:q + VK_FRONT - 1), dist)
          do z = 0, VK_FRONT - 1
            call vk_offer(dist(:, z + 1), tn, id, vk_best(:, q + z, tid))
          end do
        end do
        do q = vk_nq - mod(vk_nq, VK_FRONT), vk_nq - 1
          call vk_one(tile, vk_qv(:, q), norm, vk_qn(q), dist(:, 1))
          call vk_offer(dist(:, 1), tn, id, vk_best(:, q, tid))
        end do
      end do
    end do
  end subroutine

  subroutine vk_run()
    type(near_t) :: top(0:VK_K - 1)
    integer(int32) :: q, t, j
    do q = 0, vk_nq - 1
      vk_qn(q) = dot(vk_qv(:, q), vk_qv(:, q))
    end do
    call counter_set((vk_base%nrows + VEC - 1) / VEC)
    call run(vk_task)
    do q = 0, vk_nq - 1  ! fusion des dix meilleurs de chaque fil
      top = near_t(huge(0.0_real32), INT32_MAX)
      do t = 0, NT - 1
        do j = 0, VK_K - 1
          if (near_before(vk_best(j, q, t)%d, vk_best(j, q, t)%id, top(VK_K - 1))) &
            call near_insert(top, vk_best(j, q, t)%d, vk_best(j, q, t)%id)
        end do
      end do
      do j = 0, VK_K - 1
        if (top(j)%id == INT32_MAX) exit
        call out_int(int(q, int64))
        call out_str('|')
        call out_int(int(j + 1, int64))
        call out_str('|')
        call out_int(int(top(j)%id, int64))
        call out_str('|')
        call out_int(int(top(j)%d, int64))
        call out_str(new_line('a'))
      end do
    end do
  end subroutine

  subroutine c12_open()
    call cs_open(12)
  end subroutine
  subroutine c16_open()
    call cs_open(16)
  end subroutine
  subroutine c33_open()
    call cs_open(33)
  end subroutine
  subroutine c36_open()
    call cs_open(36)
  end subroutine

  ! ============================================================================================== principal
  subroutine main()
    character(len=4096) :: arg
    character(len=16) :: q
    procedure(run_i), pointer :: runq
    integer(int64) :: c0, c1, rate, us
    integer :: reps, r, t, y
    logical :: do_print
    if (command_argument_count() < 4) call die('usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]')
    call get_command_argument(1, q)
    call get_command_argument(2, arg)
    read (arg, *) NT
    call get_command_argument(3, arg)
    read (arg, *) reps
    call get_command_argument(4, data_dir)
    do_print = .false.
    if (command_argument_count() > 4) then
      call get_command_argument(5, arg)
      do_print = arg == '--print'
    end if
    if (NT < 1 .or. NT > MAXT) call die('nombre de fils')
    do y = 0, 199
      year_start(y) = days_from_civil(1970 + y, 1, 1)
    end do
    do t = 0, NT - 1
      call c_f_pointer(ptr(huge_alloc(SCRATCH_BYTES)), scratch(t)%p)
    end do
    runq => null()
    select case (trim(q))
    case ('t1'); call t1_open(); runq => t1_run
    case ('t6'); call t6_open(); runq => t6_run
    case ('t9'); call t9_open(); runq => t9_run
    case ('t18'); call t18_open(); runq => t18_run
    case ('ts'); call ts_open(); runq => ts_run
    case ('c4'); call c4_open(); runq => c4_run
    case ('c12'); call c12_open(); runq => cs_run
    case ('c16'); call c16_open(); runq => cs_run
    case ('c33'); call c33_open(); runq => cs_run
    case ('c36'); call c36_open(); runq => cs_run
    case ('c20'); call c20_open(); runq => c20_run
    case ('vk'); call vk_open(); runq => vk_run
    case default; call die('requête inconnue')
    end select
    call run(nothing_task)  ! crée les fils
    allocate (character(len=4096) :: res)
    do r = 0, reps - 1
      do t = 0, NT - 1
        call arena_reset(arena(t))
      end do
      res_len = 0
      call system_clock(c0, rate)
      call runq()
      call system_clock(c1)
      us = ((c1 - c0) * 1000000 + rate / 2) / rate
      arg = itoa(mod(us, 1000000_int64) + 1000000)  ! six décimales
      write (output_unit, '(a)', advance='no') 'RESULT;'//trim(q)//';p;'//itoa(int(NT, int64))//';'//itoa(int(r, int64))//';'//itoa(us / 1000000) &
        //'.'//arg(2:7)//';'//hex16(fnv1a(res, res_len))//new_line('a')
      if (do_print .and. r == reps - 1) write (output_unit, '(a)', advance='no') res(1:res_len)
      flush (output_unit)
    end do
  end subroutine
end module

program olap
  use olap_m, only: main
  implicit none
  call main()
end program
