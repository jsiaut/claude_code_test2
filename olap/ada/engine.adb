--  v7 (docs/V7.md ; olap/SPEC.md) : le banc OLAP en Ada (GNAT 16, Ada 2022).
--
--  Usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]
--    requêtes : t1 t6 t9 t18 ts (données de TPC-H) c4 c12 c16 c20 c33 c36 (ClickBench) vk (SIFT1M)
--    sortie   : une ligne « RESULT;requête;niveau;fils;répétition;secondes;empreinte » par répétition ; l'empreinte
--               est le FNV-1a 64 bits du résultat canonique, que --print écrit aussi.
--
--  La mémoire brute (colonnes chargées, arènes) est vue par des pointeurs sur des tableaux à bornes fixes, obtenus
--  d'une adresse par conversion non vérifiée ; toutes les vérifications à l'exécution sont coupées. Les primitives
--  par vecteur reçoivent leurs tableaux en paramètres : le compilateur y sait qu'un tableau d'entiers de 32 bits
--  ne recouvre pas un tableau de mots de 64 bits.
pragma Ada_2022;
pragma Suppress (All_Checks);

with Ada.Command_Line;
with Ada.Real_Time;
with Ada.Streams.Stream_IO;
with Ada.Strings.Unbounded;   use Ada.Strings.Unbounded;
with Ada.Text_IO;
with Ada.Text_IO.Text_Streams;
with Ada.Unchecked_Conversion;
with GNAT.OS_Lib;
with Interfaces;              use Interfaces;
with Interfaces.C;
use type Interfaces.C.int;
with System;                  use System;
with System.Atomic_Operations.Integer_Arithmetic;
with System.Storage_Elements; use System.Storage_Elements;

package body Engine is

   subtype I32 is Integer_32;
   subtype I64 is Integer_64;
   subtype U8 is Unsigned_8;
   subtype U32 is Unsigned_32;
   subtype U64 is Unsigned_64;
   subtype F32 is IEEE_Float_32;

   PBITS : constant := 10;                 --  bits de partition
   VEC : constant := 2048;                 --  lignes d'un vecteur
   CHUNK : constant := 16384;              --  octets utiles d'un morceau de tampon de partition
   BLOCK : constant := 65536;              --  lignes d'un bloc : un morceau
   STEP : constant := 2048;                --  lignes entre deux jalons du format ; VEC en est un multiple
   ENC_FOR : constant := 0;                --  encodages : autour du minimum,
   ENC_DICT : constant := 1;               --  dictionnaire,
   ENC_RLE : constant := 2;                --  plages ; 3 : deltas
   VK_DIM : constant := 128;               --  VK : composantes d'un vecteur
   VK_K : constant := 10;                  --  VK : voisins gardés
   VK_TILE : constant := 64;               --  VK : vecteurs d'une tranche
   NPART : constant := 2 ** PBITS;         --  partitions des grandes tables
   MAXT : constant := 64;                  --  fils au plus
   ARENA_BLOCK : constant := 32 * 2 ** 20; --  octets d'un bloc d'arène
   HUGE_PAGE : constant := 2 ** 21;        --  octets d'une page large
   AHEAD : constant := 16;                 --  tuples d'avance pour le préchargement (niveau spécialisé)
   BIG : constant := 2 ** 40;
   HK1 : constant U64 := 16#9E3779B97F4A7C15#;
   HK2 : constant U64 := 16#C2B2AE3D27D4EB4F#;

   type U8_Vec is array (I64 range <>) of U8;
   type I32_Vec is array (I64 range <>) of I32;
   type I64_Vec is array (I64 range <>) of I64;
   type U64_Vec is array (I64 range <>) of U64;
   subtype U8_Big is U8_Vec (0 .. BIG);
   subtype I32_Big is I32_Vec (0 .. BIG);
   subtype I64_Big is I64_Vec (0 .. BIG);
   subtype U64_Big is U64_Vec (0 .. BIG);
   type U8_Ptr is access all U8_Big;
   type I32_Ptr is access all I32_Big;
   type I64_Ptr is access all I64_Big;
   type U64_Ptr is access all U64_Big;
   function To_U8 is new Ada.Unchecked_Conversion (Address, U8_Ptr);
   function To_I32 is new Ada.Unchecked_Conversion (Address, I32_Ptr);
   function To_I64 is new Ada.Unchecked_Conversion (Address, I64_Ptr);
   function To_U64 is new Ada.Unchecked_Conversion (Address, U64_Ptr);
   function As_I32 is new Ada.Unchecked_Conversion (U32, I32);
   function As_I64 is new Ada.Unchecked_Conversion (U64, I64);
   function As_U64 is new Ada.Unchecked_Conversion (I64, U64);
   function Ctz (X : U64) return Integer with Import, Convention => Intrinsic, External_Name => "__builtin_ctzll";

   NT : Natural := 1;
   Data_Dir : Unbounded_String;

   procedure Die (Msg : String) is
   begin
      Ada.Text_IO.Put_Line (Ada.Text_IO.Standard_Error, "olap : " & Msg);
      GNAT.OS_Lib.OS_Exit (2);
   end Die;

   ------------------------------------------------------------------------------------------------ mémoire, arènes
   --  Toute la mémoire du programme vient du système par zones alignées sur 2 Mio, signalées comme pages larges.
   function Posix_Memalign (P : access Address; Align, N : Interfaces.C.size_t) return Interfaces.C.int
     with Import, Convention => C, External_Name => "posix_memalign";
   function Madvise (P : Address; N : Interfaces.C.size_t; Advice : Interfaces.C.int) return Interfaces.C.int
     with Import, Convention => C, External_Name => "madvise";

   function Huge_Alloc (N : I64) return Address is
      Sz : constant I64 := (N + HUGE_PAGE - 1) / HUGE_PAGE * HUGE_PAGE;
      P : aliased Address;
      Rc : Interfaces.C.int;
   begin
      if Posix_Memalign (P'Access, HUGE_PAGE, Interfaces.C.size_t (Sz)) /= 0 then
         Die ("mémoire");
      end if;
      Rc := Madvise (P, Interfaces.C.size_t (Sz), 14);  --  MADV_HUGEPAGE
      return P;
   end Huge_Alloc;

   --  Une arène par fil : allocation par déplacement d'un pointeur dans des blocs de 32 Mio, gardés d'une exécution à
   --  l'autre.
   MAXBLK : constant := 1024;
   type Block_Addrs is array (1 .. MAXBLK) of Address;
   type Block_Sizes is array (1 .. MAXBLK) of I64;
   type Arena_T is record
      Base : Block_Addrs;
      Cap : Block_Sizes;
      Used : I64 := 0;
      Nblk, Cur : Natural := 0;
   end record;
   Arenas : array (0 .. MAXT - 1) of Arena_T;

   function Arena_Alloc (A : in out Arena_T; N0 : I64) return Address is
      N : constant I64 := (N0 + 63) / 64 * 64;
      Cap : I64;
   begin
      loop
         if A.Cur > 0 and then A.Used + N <= A.Cap (A.Cur) then
            A.Used := A.Used + N;
            return A.Base (A.Cur) + Storage_Offset (A.Used - N);
         elsif A.Cur > 0 and then A.Cur < A.Nblk and then A.Cap (A.Cur + 1) >= N then
            A.Cur := A.Cur + 1;
            A.Used := 0;
         else
            if A.Nblk = MAXBLK then
               Die ("arène");
            end if;
            Cap := I64'Max (N, ARENA_BLOCK);
            for I in reverse A.Cur + 1 .. A.Nblk loop  --  le nouveau bloc prend place après le bloc en cours
               A.Base (I + 1) := A.Base (I);
               A.Cap (I + 1) := A.Cap (I);
            end loop;
            A.Nblk := A.Nblk + 1;
            A.Cur := A.Cur + 1;
            A.Base (A.Cur) := Huge_Alloc (Cap);
            A.Cap (A.Cur) := Cap;
            A.Used := 0;
         end if;
      end loop;
   end Arena_Alloc;

   procedure Arena_Reset (A : in out Arena_T) is
   begin
      A.Cur := Natural'Min (1, A.Nblk);
      A.Used := 0;
   end Arena_Reset;

   ------------------------------------------------------------------------------------------------ fils persistants
   --  Des tâches créées une fois, bloquées entre deux phases sur l'entrée d'un objet protégé. Le fil principal est
   --  le fil 0.
   type Task_Fn is access procedure (Tid : Natural);
   type Flags is array (1 .. MAXT - 1) of Boolean;

   protected Pool is
      procedure Post (Fn : Task_Fn; N : Natural);
      entry Get (Positive range 1 .. MAXT - 1) (Fn : out Task_Fn);
      procedure Done;
      entry Wait_All;
   private
      Job : Task_Fn;
      Ready : Flags := [others => False];
      Pending : Natural := 0;
   end Pool;

   protected body Pool is
      procedure Post (Fn : Task_Fn; N : Natural) is
      begin
         Job := Fn;
         Pending := N;
         for I in 1 .. N loop
            Ready (I) := True;
         end loop;
      end Post;

      entry Get (for I in Positive range 1 .. MAXT - 1) (Fn : out Task_Fn) when Ready (I) is
      begin
         Ready (I) := False;
         Fn := Job;
      end Get;

      procedure Done is
      begin
         Pending := Pending - 1;
      end Done;

      entry Wait_All when Pending = 0 is
      begin
         null;
      end Wait_All;
   end Pool;

   task type Worker (Tid : Natural);
   type Worker_Ptr is access Worker;

   task body Worker is
      Fn : Task_Fn;
   begin
      loop
         Pool.Get (Tid) (Fn);
         exit when Fn = null;
         Fn (Tid);
         Pool.Done;
      end loop;
   end Worker;

   --  Exécute Fn sur tous les fils et attend la fin de tous.
   procedure Run (Fn : Task_Fn) is
   begin
      if NT > 1 then
         Pool.Post (Fn, NT - 1);
      end if;
      Fn (0);
      if NT > 1 then
         Pool.Wait_All;
      end if;
   end Run;

   --  Compteur de morceaux partagé : la seule opération atomique.
   type Atomic_I64 is new I64 with Atomic;
   package Atomic_Ops is new System.Atomic_Operations.Integer_Arithmetic (Atomic_I64);
   Ctr_Next : aliased Atomic_I64 := 0;
   Ctr_N : I64 := 0;

   procedure Counter_Set (N : I64) is
   begin
      Ctr_Next := 0;
      Ctr_N := N;
   end Counter_Set;

   function Take return I64 is
      I : constant I64 := I64 (Atomic_Ops.Atomic_Fetch_And_Add (Ctr_Next, 1));
   begin
      return (if I < Ctr_N then I else -1);
   end Take;

   ------------------------------------------------------------------------------------------------ colonnes
   type Dir_Entry is record  --  une entrée du répertoire des blocs : 48 octets
      Lo, Hi, Data_Off, Aux_Off : I64;
      Width, Count, Enc, Par : I32;
   end record with Convention => C;
   type Dir_Vec is array (I64 range 0 .. BIG) of Dir_Entry;
   type Dir_Ptr is access all Dir_Vec;
   function To_Dir is new Ada.Unchecked_Conversion (Address, Dir_Ptr);

   type Col is record
      Size, Nrows, Nblocks, Aux_Count : I64 := 0;
      Kind, Vtype : U32 := 0;
      Dir : Dir_Ptr;   --  répertoire
      Data : U64_Ptr;  --  zone des valeurs
      Aux : U8_Ptr;    --  zone annexe
   end record;

   --  Lectures sans alignement dans les octets d'une colonne.
   type W64 is record
      V : U64;
   end record;
   for W64 use record
      V at 0 range 0 .. 63;
   end record;
   for W64'Alignment use 1;
   type W64_Ptr is access all W64;
   function To_W64 is new Ada.Unchecked_Conversion (Address, W64_Ptr);
   type W32 is record
      V : U32;
   end record;
   for W32 use record
      V at 0 range 0 .. 31;
   end record;
   for W32'Alignment use 1;
   type W32_Ptr is access all W32;
   function To_W32 is new Ada.Unchecked_Conversion (Address, W32_Ptr);

   function Load64 (P : U8_Ptr; I : I64) return U64 is (To_W64 (P (I)'Address).V) with Inline;
   function Load32 (P : U8_Ptr; I : I64) return U32 is (To_W32 (P (I)'Address).V) with Inline;

   function Col_Open (Table, Name : String) return Col is
      use Ada.Streams;
      use Ada.Streams.Stream_IO;
      F : File_Type;
      C : Col;
      Base : Address;
      B : U8_Ptr;
   begin
      Open (F, In_File, To_String (Data_Dir) & "/" & Table & "/" & Name & ".msc");
      C.Size := I64 (Size (F));
      Base := Huge_Alloc (C.Size + 64);  --  la colonne est lue en entier : données chaudes, en pages larges
      declare
         Buf : Stream_Element_Array (1 .. Stream_Element_Offset (C.Size)) with Import, Address => Base;
         Last : Stream_Element_Offset;
      begin
         Read (F, Buf, Last);
         if I64 (Last) /= C.Size then
            Die ("lecture");
         end if;
      end;
      Close (F);
      B := To_U8 (Base);
      for I in C.Size .. C.Size + 63 loop
         B (I) := 0;
      end loop;
      if B (0) /= Character'Pos ('M') or else B (1) /= Character'Pos ('S') or else B (2) /= Character'Pos ('C')
        or else B (3) /= Character'Pos ('2')
      then
         Die ("format");
      end if;
      C.Kind := Load32 (B, 4);
      C.Vtype := Load32 (B, 8);
      if Load32 (B, 12) /= BLOCK then
         Die ("taille de bloc");
      end if;
      C.Nrows := I64 (Load64 (B, 16));
      C.Nblocks := I64 (Load64 (B, 24));
      C.Dir := To_Dir (Base + Storage_Offset (Load64 (B, 32)));
      C.Data := To_U64 (Base + Storage_Offset (Load64 (B, 40)));
      C.Aux := To_U8 (Base + Storage_Offset (Load64 (B, 48)));
      C.Aux_Count := I64 (Load64 (B, 56));
      return C;
   exception
      when Name_Error | Use_Error =>
         Die ("ouverture de " & Table & "/" & Name);
         return C;
   end Col_Open;

   --  Entrée d'un dictionnaire : position dans la zone annexe et longueur.
   procedure Dict_Entry (C : Col; Code : I64; Off : out I64; Len : out I64) is
      P0 : constant I64 := I64 (Load32 (C.Aux, 4 * Code));
      P1 : constant I64 := I64 (Load32 (C.Aux, 4 * Code + 4));
   begin
      Len := P1 - P0;
      Off := 4 * (C.Aux_Count + 1) + P0;
   end Dict_Entry;

   ------------------------------------------------------------------------------------------------ hachage
   function Hash64 (K : U64) return U64 is
      X : constant U64 := K * HK1;
   begin
      return X xor Shift_Right (X, 32);
   end Hash64;
   pragma Inline (Hash64);

   function Hash_Key (K : I64) return U64 is (Hash64 (As_U64 (K))) with Inline;

   --  Octets : deux voies de mots de 64 bits ; le dernier mot, incomplet, est masqué (8 octets lisibles après la fin).
   function Hash_Bytes (Bytes : U8_Ptr; P0 : I64; N0 : I32) return U64 is
      P : I64 := P0;
      N : I32 := N0;
      H1 : U64 := HK1 xor U64 (N0);
      H2 : U64 := HK2;
      H : U64;
   begin
      while N >= 16 loop
         H1 := (Rotate_Left (H1, 5) xor Load64 (Bytes, P)) * HK1;
         H2 := (Rotate_Left (H2, 5) xor Load64 (Bytes, P + 8)) * HK2;
         P := P + 16;
         N := N - 16;
      end loop;
      if N >= 8 then
         H1 := (Rotate_Left (H1, 5) xor Load64 (Bytes, P)) * HK1;
         P := P + 8;
         N := N - 8;
      end if;
      if N > 0 then
         H2 := (Rotate_Left (H2, 5) xor (Load64 (Bytes, P) and (Shift_Left (U64'(1), Natural (8 * N)) - 1))) * HK2;
      end if;
      H := (H1 xor Rotate_Left (H2, 32)) * HK1;
      H := H xor Shift_Right (H, 32);
      return (if H = 0 then 1 else H);  --  0 marque une case vide
   end Hash_Bytes;
   pragma Inline (Hash_Bytes);

   function Part_Of (H : U64) return Natural is (Natural (Shift_Right (H, 64 - PBITS))) with Inline;

   --  Hachages d'un vecteur de clés.
   procedure Hash_Ints (N : I64; Key : I32_Vec; H : in out U64_Vec) is
   begin
      for I in 0 .. N - 1 loop
         H (H'First + I) := Hash_Key (I64 (Key (Key'First + I)));
      end loop;
   end Hash_Ints;

   procedure Hash_Longs (N : I64; Key : U64_Vec; H : in out U64_Vec) is
   begin
      for I in 0 .. N - 1 loop
         H (H'First + I) := Hash64 (Key (Key'First + I));
      end loop;
   end Hash_Longs;

   ------------------------------------------------------------------------------------------------ table de hachage
   --  Adressage ouvert, sondage linéaire, capacité en puissance de deux, clé et valeur dans la même case ; doublement
   --  quand la table est à moitié pleine. Clés entières positives ou nulles ; -1 marque une case vide. Les fonctions
   --  rendent le rang de la case, ou -1.
   type Cell is record
      Key, Val : I64;
   end record with Convention => C;
   type Cell_Vec is array (I64 range 0 .. BIG) of Cell;
   type Cell_Ptr is access all Cell_Vec;
   function To_Cells is new Ada.Unchecked_Conversion (Address, Cell_Ptr);
   type Map is record
      Cells : Cell_Ptr;
      Mask, Count : I64 := 0;
      Arena : Natural := 0;
   end record;

   procedure Map_Init (M : out Map; A : Natural; Cap : I64) is
   begin
      M.Cells := To_Cells (Arena_Alloc (Arenas (A), Cap * 16));
      for I in 0 .. Cap - 1 loop
         M.Cells (I) := (-1, -1);
      end loop;
      M.Arena := A;
      M.Mask := Cap - 1;
      M.Count := 0;
   end Map_Init;

   function Pow2_For (N : I64) return I64 is  --  capacité pour n clés : au moins le double, 16 au moins
      Cap : I64 := 16;
   begin
      while Cap < 2 * N loop
         Cap := Cap * 2;
      end loop;
      return Cap;
   end Pow2_For;

   --  Capacité de départ d'une table d'agrégation qui recevra n tuples.
   function Pow2_Start (N : I64) return I64 is (Pow2_For (N / 8));

   function Map_Find_H (M : Map; Key : I64; H : U64) return I64 is  --  H : hachage de la clé
      I : I64 := I64 (H and U64 (M.Mask));
   begin
      loop
         if M.Cells (I).Key = Key then
            return I;
         end if;
         if M.Cells (I).Key = -1 then
            return -1;
         end if;
         I := I64 (U64 (I + 1) and U64 (M.Mask));
      end loop;
   end Map_Find_H;
   pragma Inline (Map_Find_H);

   function Map_Find (M : Map; Key : I64) return I64 is (Map_Find_H (M, Key, Hash_Key (Key))) with Inline;

   procedure Map_Grow (M : in out Map) is
      Old : constant Map := M;
      I : I64;
   begin
      Map_Init (M, Old.Arena, 2 * (Old.Mask + 1));
      for J in 0 .. Old.Mask loop
         if Old.Cells (J).Key /= -1 then
            I := I64 (Hash_Key (Old.Cells (J).Key) and U64 (M.Mask));
            while M.Cells (I).Key /= -1 loop
               I := I64 (U64 (I + 1) and U64 (M.Mask));
            end loop;
            M.Cells (I) := Old.Cells (J);
         end if;
      end loop;
      M.Count := Old.Count;
   end Map_Grow;

   --  Rend le rang de la case de la clé, créée avec la valeur 0 si elle manquait (Fresh le dit).
   function Map_Upsert (M : in out Map; Key : I64; Fresh : out Boolean) return I64 is
      I : I64;
   begin
      if (M.Count + 1) * 2 > M.Mask + 1 then
         Map_Grow (M);
      end if;
      I := I64 (Hash_Key (Key) and U64 (M.Mask));
      loop
         if M.Cells (I).Key = Key then
            Fresh := False;
            return I;
         end if;
         if M.Cells (I).Key = -1 then
            M.Cells (I) := (Key, 0);
            M.Count := M.Count + 1;
            Fresh := True;
            return I;
         end if;
         I := I64 (U64 (I + 1) and U64 (M.Mask));
      end loop;
   end Map_Upsert;
   pragma Inline (Map_Upsert);

   --  Filtre de Bloom par blocs, devant les sondes de semi-jointure : 16 bits par clé, deux bits dans un même mot de
   --  64 bits. Un refus est sûr ; une acceptation se confirme dans la table.
   type Bloom is record
      Bits : U64_Ptr;
      Mask : U64 := 0;
   end record;

   procedure Bloom_Init (F : out Bloom; A : Natural; Nkeys : I64) is
      Words : I64 := 64;
   begin
      while Words * 4 < Nkeys loop
         Words := Words * 2;
      end loop;
      F.Bits := To_U64 (Arena_Alloc (Arenas (A), Words * 8));
      for I in 0 .. Words - 1 loop
         F.Bits (I) := 0;
      end loop;
      F.Mask := U64 (Words - 1);
   end Bloom_Init;

   function Bloom_Bits (H : U64) return U64 is
     (Shift_Left (U64'(1), Natural (H and 63)) or Shift_Left (U64'(1), Natural (Shift_Right (H, 6) and 63)))
     with Inline;

   procedure Bloom_Add (F : in out Bloom; H : U64) is
      I : constant I64 := I64 (Shift_Right (H, 12) and F.Mask);
   begin
      F.Bits (I) := F.Bits (I) or Bloom_Bits (H);
   end Bloom_Add;

   function Bloom_Test (F : Bloom; H : U64) return Boolean is
      M : constant U64 := Bloom_Bits (H);
   begin
      return (F.Bits (I64 (Shift_Right (H, 12) and F.Mask)) and M) = M;
   end Bloom_Test;
   pragma Inline (Bloom_Test);

   --  Même table pour des clés faites d'un entier et d'une chaîne : la case garde le hachage, l'entier, la position
   --  et la longueur de la chaîne, et un compte. Hachage nul : case vide.
   type SCell is record
      Hash : U64;
      Ikey, Ref : I64;
      Len, Count : I32;
   end record with Convention => C;
   type SCell_Vec is array (I64 range 0 .. BIG) of SCell;
   type SCell_Ptr is access all SCell_Vec;
   function To_SCells is new Ada.Unchecked_Conversion (Address, SCell_Ptr);
   type SMap is record
      Cells : SCell_Ptr;
      Mask, N : I64 := 0;
      Arena : Natural := 0;
      Bytes : U8_Ptr;
   end record;

   procedure SMap_Init (M : out SMap; A : Natural; Cap : I64; Bytes : U8_Ptr) is
   begin
      M.Cells := To_SCells (Arena_Alloc (Arenas (A), Cap * 32));
      for I in 0 .. Cap - 1 loop
         M.Cells (I) := (0, 0, 0, 0, 0);
      end loop;
      M.Arena := A;
      M.Mask := Cap - 1;
      M.N := 0;
      M.Bytes := Bytes;
   end SMap_Init;

   procedure SMap_Grow (M : in out SMap) is
      Old : constant SMap := M;
      I : I64;
   begin
      SMap_Init (M, Old.Arena, 2 * (Old.Mask + 1), Old.Bytes);
      for J in 0 .. Old.Mask loop
         if Old.Cells (J).Hash /= 0 then
            I := I64 (Old.Cells (J).Hash and U64 (M.Mask));
            while M.Cells (I).Hash /= 0 loop
               I := I64 (U64 (I + 1) and U64 (M.Mask));
            end loop;
            M.Cells (I) := Old.Cells (J);
         end if;
      end loop;
      M.N := Old.N;
   end SMap_Grow;

   procedure SMap_Add (M : in out SMap; Hash : U64; Ikey, Ref : I64; Len : I32) is
      I : I64;
      L : constant I64 := I64 (Len);
   begin
      if (M.N + 1) * 2 > M.Mask + 1 then
         SMap_Grow (M);
      end if;
      I := I64 (Hash and U64 (M.Mask));
      loop
         declare
            C : SCell renames M.Cells (I);
         begin
            if C.Hash = Hash and then C.Ikey = Ikey and then C.Len = Len
              and then M.Bytes (C.Ref .. C.Ref + L - 1) = M.Bytes (Ref .. Ref + L - 1)
            then
               C.Count := C.Count + 1;
               return;
            end if;
            if C.Hash = 0 then
               C := (Hash, Ikey, Ref, Len, 1);
               M.N := M.N + 1;
               return;
            end if;
         end;
         I := I64 (U64 (I + 1) and U64 (M.Mask));
      end loop;
   end SMap_Add;
   pragma Inline (SMap_Add);

   ------------------------------------------------------------------------------------------------ partitions
   --  Tampons d'un fil : pour chaque partition, une liste de morceaux de CHUNK octets pris dans son arène. Les
   --  champs Fill et Wc ne servent qu'au niveau spécialisé (un tampon de 64 octets par partition).
   type PChunk is record  --  en-tête d'un morceau : 64 octets
      Next : Address;
      Used : I32;
      Pad : I32;
      Fill : I64_Vec (1 .. 6);
   end record with Convention => C;
   type PChunk_Ptr is access all PChunk;
   function To_Chunk is new Ada.Unchecked_Conversion (Address, PChunk_Ptr);
   type Part_Addrs is array (0 .. NPART - 1) of Address;
   type Part_Fill is array (0 .. NPART - 1) of U8;
   type Parts is record
      Cur, Lim, Head, Tail : Part_Addrs;
      Fill : Part_Fill;
      Tsize : I64 := 0;
      Arena : Natural := 0;
      Wc : Address := Null_Address;
   end record;
   Parts1, Parts2 : array (0 .. MAXT - 1) of Parts;

   function Parts_Count (K : Natural) return I64 is  --  tuples de la partition K dans les tampons de tous les fils
      N : I64 := 0;
      Ch : Address;
   begin
      for T in 0 .. NT - 1 loop
         Ch := Parts1 (T).Head (K);
         while Ch /= Null_Address loop
            N := N + I64 (To_Chunk (Ch).Used) / Parts1 (T).Tsize;
            Ch := To_Chunk (Ch).Next;
         end loop;
      end loop;
      return N;
   end Parts_Count;

   --  tuples des partitions
   type T9_Tuple is record
      Okey, Nation : I32;
      Amount : I64;
   end record with Convention => C;
   type T9_Tuple_Vec is array (I64 range 0 .. BIG) of T9_Tuple;
   type T9_Tuple_Ptr is access all T9_Tuple_Vec;
   function To_T9 is new Ada.Unchecked_Conversion (Address, T9_Tuple_Ptr);
   type Pair is record  --  (commande, date) de T9 ; (commande, quantité) de T18
      Key, Val : I32;
   end record with Convention => C;
   type Pair_Vec is array (I64 range 0 .. BIG) of Pair;
   type Pair_Ptr is access all Pair_Vec;
   function To_Pair is new Ada.Unchecked_Conversion (Address, Pair_Ptr);
   type STuple is record
      Hash : U64;
      Ikey, Ref : I64;
      Len, Pad : I32;
   end record with Convention => C;
   type STuple_Vec is array (I64 range 0 .. BIG) of STuple;
   type STuple_Ptr is access all STuple_Vec;
   function To_STuple is new Ada.Unchecked_Conversion (Address, STuple_Ptr);

   ------------------------------------------------------------------------------------------------ état des fils
   subtype V32 is I32_Vec (0 .. VEC + 15);
   subtype V64 is I64_Vec (0 .. VEC + 15);
   subtype VU64 is U64_Vec (0 .. VEC + 15);
   subtype B32 is I32_Vec (0 .. BLOCK + 63);
   type Scratch is record
      A, B, C, D, E, F, G, Sel, Sel2, Sel3, Pos, Tmp : V32;
      X, Y : V64;
      H : VU64;
      Len, Rows : B32;
   end record;
   type Scratch_Ptr is access all Scratch;
   function To_Scratch is new Ada.Unchecked_Conversion (Address, Scratch_Ptr);
   Scr : array (0 .. MAXT - 1) of Scratch_Ptr;

   --  Liste d'entiers de 64 bits dans une arène.
   type List is record
      V : I64_Ptr;
      N, Cap : I64 := 0;
      Arena : Natural := 0;
   end record;
   type Lists is array (0 .. MAXT - 1) of List;
   L1, L2, L3, L4 : Lists;

   procedure List_Init (L : out List; A : Natural) is
   begin
      L.V := null;
      L.N := 0;
      L.Cap := 0;
      L.Arena := A;
   end List_Init;

   procedure List_Push (L : in out List; X : I64) is
   begin
      if L.N = L.Cap then
         declare
            Cap : constant I64 := (if L.Cap > 0 then 2 * L.Cap else 1024);
            V : constant I64_Ptr := To_I64 (Arena_Alloc (Arenas (L.Arena), Cap * 8));
         begin
            for I in 0 .. L.N - 1 loop
               V (I) := L.V (I);
            end loop;
            L.V := V;
            L.Cap := Cap;
         end;
      end if;
      L.V (L.N) := X;
      L.N := L.N + 1;
   end List_Push;

   ------------------------------------------------------------------------------------------------ deux niveaux
   --  Les primitives qui dépendent du niveau : leur corps est dans une sous-unité, choisie à la compilation.
   type Agg1 is record  --  un groupe de T1
      Qty, Base, Disc_Price, Charge, Disc, Count, Pad1, Pad2 : I64;
   end record;
   type Agg1_Array is array (0 .. 5) of Agg1;

   package Level is
      function Name return Character with Inline;
      function Special return Boolean with Inline;
      --  Décode N valeurs de W bits, compactées à partir du mot Off de la zone des valeurs de C, et leur ajoute
      --  Base ; écrit des groupes entiers (de 64 valeurs au niveau portable, de 16 au niveau spécialisé).
      procedure Unpack_Bits (C : Col; Off : I64; W : Natural; N : I64; Base : U32; Outp : in out I32_Vec);
      --  Les mêmes valeurs aux positions Pos (rangs à partir du mot Off), dans l'ordre.
      procedure Sel_Bits (C : Col; Off : I64; W : Natural; Base : U32; Pos : I32_Vec; N : I64; Outp : in out I32_Vec);
      --  Deltas : Outp porte les écarts d'un vecteur de N lignes ; il reçoit ses valeurs, la première étant celle
      --  du jalon.
      procedure Prefix_Sum (Outp : in out I32_Vec; N : I64; First : I32);
      --  Produit scalaire de deux vecteurs de VK, en simple précision, lus à leurs adresses ; il sert aux normes.
      function Dot (A, B : Address) return F32 with Inline;
      --  VK, la tranche transposée (SPEC, 4.9). T reçoit les N vecteurs lus en V, composante par composante
      --  (T (K * VK_TILE + J) : composante K du vecteur J), complétés par des zéros jusqu'à VK_TILE.
      procedure Vk_Transpose (V : Address; N : I64; T : Address);
      --  Requêtes menées de front devant une tranche : 2 au niveau portable, 4 au niveau spécialisé.
      function Vk_Front return I64 with Inline;
      --  Distances d'une requête, puis de Vk_Front requêtes qui se suivent, aux VK_TILE vecteurs de la tranche T :
      --  Q les requêtes, Qn leurs normes, Norm celles des vecteurs ; Dist reçoit VK_TILE distances par requête.
      procedure Vk_One (T, Q, Norm, Qn, Dist : Address);
      procedure Vk_Many (T, Q, Norm, Qn, Dist : Address);
      --  Distances d'une tranche qui ne dépassent pas W : leur nombre au niveau portable, leur masque (un bit par
      --  vecteur) au niveau spécialisé ; zéro quand il n'y en a aucune.
      function Vk_Reach (Dist : Address; W : F32) return U64 with Inline;
      --  Positions (Base + I) des valeurs V (I) comprises entre Lo et Hi, bornes comprises ; sans branchement.
      function Sel_Between (V : I32_Vec; N : I64; Lo, Hi : I32; Base : I64; Pos : in out I32_Vec) return I64;
      --  Parmi N entrées (position, charge) : garde celles dont la valeur V (I) est entre Lo et Hi.
      function Keep_Between
        (V, Pos_In, Pay_In : I32_Vec; N : I64; Lo, Hi : I32; Pos_Out, Pay_Out : in out I32_Vec) return I64;
      --  Agrégation de T1 : un vecteur de N lignes dans le tableau des six groupes ; Has_Ship : seules comptent les
      --  lignes dont la date ne dépasse pas Cut.
      procedure T1_Aggregate
        (Agg : in out Agg1_Array; Grp, Qty, Ext, Disc : I32_Vec; Dp, Ch : I64_Vec; Has_Ship : Boolean;
         Ship : I32_Vec; Cut : I32; N : I64; Sel : in out I32_Vec);
      procedure Parts_Init (P : in out Parts; A : Natural; Tsize : I64);
      function Parts_Push (P : in out Parts; K : Natural) return Address with Inline;  --  adresse du prochain tuple
      procedure Parts_Close (P : in out Parts);
      procedure Prefetch (A : Address) with Inline;
      --  Recherche de sous-chaîne : positions examinées d'un coup au niveau spécialisé (0 : aucune), et candidates.
      function Search_Step return I64 with Inline;
      function Search_Candidates (P : Address; M : I64; C0, C1 : U8) return U64 with Inline;
   end Level;

   package body Level is separate;
   use Level;

   ------------------------------------------------------------------------------------------------ encodages
   --  Dictionnaire : chaque code devient sa valeur.
   procedure Dict_Map (Dict : I32_Ptr; Outp : in out I32_Vec; N : I64) is
   begin
      for I in Outp'First .. Outp'First + N - 1 loop
         Outp (I) := Dict (I64 (Outp (I)));
      end loop;
   end Dict_Map;

   --  Plages : les lignes [Start, Start + N) du bloc, remplies plage par plage à partir de celle du jalon.
   procedure Fill_Runs (Marks, Val, Fin : I32_Ptr; Start, N : I64; Outp : in out I32_Vec) is
      Stop : constant I64 := Start + N;
      R : I64 := I64 (Marks (Start / STEP));
      Row : I64 := Start;
      E : I64;
   begin
      while Row < Stop loop
         E := I64'Min (I64 (Fin (R)), Stop);
         Outp (Outp'First + Row - Start .. Outp'First + E - Start - 1) := [others => Val (R)];
         Row := E;
         R := R + 1;
      end loop;
   end Fill_Runs;

   --  Décode N valeurs du bloc B à partir de la ligne Start (multiple de 64 ; de STEP si le bloc est en plages ou en
   --  deltas). Hors plages, écrit des groupes entiers.
   procedure Unpack (C : Col; B : I64; Start, N : I64; Outp : in out I32_Vec) is
      E : Dir_Entry renames C.Dir (B);
      W : constant Natural := Natural (E.Width);
      Off : constant I64 := E.Data_Off / 8;  --  premier mot du bloc
      Par : constant I64 := I64 (E.Par);
      Halves : constant Address := C.Data (Off)'Address;
   begin
      case E.Enc is
         when ENC_FOR =>
            Unpack_Bits (C, Off + Start / 64 * I64 (W), W, N, U32'Mod (E.Lo), Outp);
         when ENC_DICT =>  --  le dictionnaire, complété à un mot, puis les codes
            Unpack_Bits (C, Off + (Par + 1) / 2 + Start / 64 * I64 (W), W, N, 0, Outp);
            Dict_Map (To_I32 (Halves), Outp, N);
         when ENC_RLE =>   --  jalons, valeurs, fins
            Fill_Runs (To_I32 (Halves), To_I32 (Halves + Storage_Offset (4 * (BLOCK / STEP))),
                       To_I32 (Halves + Storage_Offset (4 * (BLOCK / STEP + Par))), Start, N, Outp);
         when others =>    --  deltas : premières valeurs des vecteurs, plus petit écart, puis les écarts
            declare
               First : constant I32_Ptr := To_I32 (Halves);
               Dmin : constant U32 := U32'Mod (First (BLOCK / STEP));
               Deltas : constant I64 := Off + (BLOCK / STEP + 2) / 2;
               O : I64 := 0;
               M : I64;
            begin
               while O < N loop  --  vecteur par vecteur : chacun repart de son jalon
                  M := I64'Min (N - O, STEP);
                  Unpack_Bits (C, Deltas + (Start + O) / 64 * I64 (W), W, M, Dmin, Outp (Outp'First + O .. Outp'Last));
                  Prefix_Sum (Outp (Outp'First + O .. Outp'Last), M, First ((Start + O) / STEP));
                  O := O + STEP;
               end loop;
            end;
      end case;
   end Unpack;

   --  Décode les valeurs du bloc B aux positions Pos (lignes dans le bloc), dans l'ordre. Sur un bloc en plages ou en
   --  deltas, le vecteur qui porte la position est décodé en entier dans Tmp.
   procedure Unpack_Sel (C : Col; B : I64; Pos : I32_Vec; N : I64; Outp : in out I32_Vec; Tmp : in out I32_Vec) is
      E : Dir_Entry renames C.Dir (B);
      W : constant Natural := Natural (E.Width);
      Off : constant I64 := E.Data_Off / 8;
   begin
      if E.Enc = ENC_FOR then
         Sel_Bits (C, Off, W, U32'Mod (E.Lo), Pos, N, Outp);
      elsif E.Enc = ENC_DICT then
         Sel_Bits (C, Off + (I64 (E.Par) + 1) / 2, W, 0, Pos, N, Outp);
         Dict_Map (To_I32 (C.Data (Off)'Address), Outp, N);
      else
         declare
            Cur : I64 := -1;
            P, V : I64;
         begin
            for I in 0 .. N - 1 loop
               P := I64 (Pos (Pos'First + I));
               V := P / STEP;
               if V /= Cur then
                  Cur := V;
                  Unpack (C, B, V * STEP, I64'Min (I64 (E.Count) - V * STEP, STEP), Tmp);
               end if;
               Outp (Outp'First + I) := Tmp (Tmp'First + P - V * STEP);
            end loop;
         end;
      end if;
   end Unpack_Sel;

   ------------------------------------------------------------------------------------------------ résultat
   Res : Unbounded_String;

   procedure Out_Str (S : String) is
   begin
      Append (Res, S);
   end Out_Str;

   procedure Out_Bytes (Bytes : U8_Ptr; Off : I64; N : I64) is
      S : String (1 .. Natural (N)) with Import, Address => Bytes (Off)'Address;
   begin
      Append (Res, S);
   end Out_Bytes;

   function Img (V : I64) return String is
      S : constant String := I64'Image (V);
   begin
      return (if V >= 0 then S (S'First + 1 .. S'Last) else S);
   end Img;

   procedure Out_Int (V : I64) is
   begin
      Append (Res, Img (V));
   end Out_Int;

   function Fnv1a (S : String) return U64 is
      H : U64 := 16#CBF29CE484222325#;
   begin
      for Ch of S loop
         H := (H xor Character'Pos (Ch)) * 16#100000001B3#;
      end loop;
      return H;
   end Fnv1a;

   function Hex16 (H : U64) return String is
      Digit : constant String := "0123456789abcdef";
      S : String (1 .. 16);
   begin
      for I in 0 .. 15 loop
         S (I + 1) := Digit (Natural (Shift_Right (H, 60 - 4 * I) and 15) + 1);
      end loop;
      return S;
   end Hex16;

   ------------------------------------------------------------------------------------------------ dates
   function Days_From_Civil (Y0, M, D : Integer) return I32 is  --  jours depuis le 1er janvier 1970
      Y : constant Integer := (if M <= 2 then Y0 - 1 else Y0);
      Era : constant Integer := (if Y >= 0 then Y else Y - 399) / 400;
      Yoe : constant Integer := Y - Era * 400;
      Doy : constant Integer := (153 * (M + (if M > 2 then -3 else 9)) + 2) / 5 + D - 1;
      Doe : constant Integer := Yoe * 365 + Yoe / 4 - Yoe / 100 + Doy;
   begin
      return I32 (Era * 146097 + Doe - 719468);
   end Days_From_Civil;

   Year_Start : array (0 .. 199) of I32;  --  premier jour de chaque année à partir de 1970

   function Year_Of (Days : I32) return I64 is
      Y : Integer := Integer (Days) / 366;
   begin
      while Year_Start (Y + 1) <= Days loop
         Y := Y + 1;
      end loop;
      return I64 (1970 + Y);
   end Year_Of;

   ------------------------------------------------------------------------------------------------ sous-chaînes
   ONES : constant U64 := 16#0101010101010101#;
   HIGHS : constant U64 := 16#8080808080808080#;

   function Zero_Bytes (X : U64) return U64 is  --  bit de poids fort de chaque octet nul de X, exactement
     ((not (((X and not HIGHS) + not HIGHS) or X)) and HIGHS) with Inline;

   --  Lignes d'un bloc de chaînes qui contiennent l'aiguille (2 octets au moins) : les octets du bloc sont parcourus
   --  d'un trait, par mots de 8 octets ; une position est candidate si elle porte le premier octet de l'aiguille et
   --  si la position décalée de sa longueur moins un porte le dernier. Une occurrence compte si elle tient dans une
   --  ligne, et une ligne compte une fois. Buf : les octets de la colonne ; At0 : position du bloc.
   function Search_Block
     (Buf : U8_Ptr; At0 : I64; Nbytes : I64; Len : I32_Vec; Needle : String; Rows : in out I32_Vec) return I64
   is
      M : constant I64 := Needle'Length;
      C0 : constant U8 := Character'Pos (Needle (Needle'First));
      C1 : constant U8 := Character'Pos (Needle (Needle'Last));
      First : constant U64 := ONES * U64 (C0);
      Last : constant U64 := ONES * U64 (C1);
      Stop : constant I64 := (if Nbytes >= M then Nbytes - M + 1 else 0);  --  positions de départ : [0, Stop)
      R : I64 := 0;
      K : I64 := 0;
      Row_End : I64 := (if Nbytes > 0 then I64 (Len (0)) else 0);
      I : I64 := 0;
      Cand : U64;
      Step, Next, Pos : I64;
      Shift : Natural;
      Equal : Boolean;
   begin
      while I < Stop loop
         Cand := 0;
         Step := 8;
         Shift := 3;  --  un bit candidat par octet du mot : rang du bit / 8
         if Search_Step > 0 then
            --  plusieurs positions d'un coup, un bit candidat par position ; la boucle ne s'arrête qu'à une candidate
            while I + Search_Step + M - 1 <= Nbytes loop
               Cand := Search_Candidates (Buf (At0 + I)'Address, M, C0, C1);
               exit when Cand /= 0;
               I := I + Search_Step;
            end loop;
         end if;
         if Cand /= 0 then
            Step := Search_Step;
            Shift := 0;
         else
            while I + 8 <= Stop loop  --  boucle serrée sur les mots sans candidate
               Cand := Zero_Bytes ((Load64 (Buf, At0 + I) xor First) or (Load64 (Buf, At0 + I + M - 1) xor Last));
               exit when Cand /= 0;
               I := I + 8;
            end loop;
            if Cand = 0 then  --  fin du bloc : moins de 8 positions, octet par octet
               for J in I .. Stop - 1 loop
                  if Buf (At0 + J) = C0 and then Buf (At0 + J + M - 1) = C1 then
                     Cand := Cand or Shift_Left (U64'(16#80#), Natural (8 * (J - I)));
                  end if;
               end loop;
            end if;
         end if;
         Next := I + Step;
         while Cand /= 0 loop
            Pos := I + I64 (Shift_Right (U64 (Ctz (Cand)), Shift));
            Cand := Cand and (Cand - 1);
            Equal := True;
            for J in 1 .. M - 2 loop
               if Buf (At0 + Pos + J) /= Character'Pos (Needle (Needle'First + Integer (J))) then
                  Equal := False;
                  exit;
               end if;
            end loop;
            if Equal then
               while Row_End <= Pos loop
                  R := R + 1;
                  Row_End := Row_End + I64 (Len (R));
               end loop;
               if Pos + M <= Row_End then  --  la suite de la ligne est sautée
                  Rows (K) := I32 (R);
                  K := K + 1;
                  Next := Row_End;
                  exit;
               end if;
            end if;
         end loop;
         I := Next;
      end loop;
      return K;
   end Search_Block;

   --  Longueurs d'un bloc de chaînes (dans Len) ; rend le nombre de ses octets.
   function Block_Lengths (C : Col; B : I64; Len : in out I32_Vec) return I64 is
      N : constant I64 := I64 (C.Dir (B).Count);
      Total : I64 := 0;
   begin
      Unpack (C, B, 0, N, Len);
      for I in 0 .. N - 1 loop
         Total := Total + I64 (Len (I));
      end loop;
      return Total;
   end Block_Lengths;

   ------------------------------------------------------------------------------------------------ dix premiers
   type Top is record
      Count, Len : I32;
      Ikey, Ref : I64;
   end record;
   type Top_Array is array (0 .. 9) of Top;
   type Top10 is record
      T : Top_Array;
      N : Natural := 0;
   end record;

   --  Ordre : compte décroissant, entier croissant, chaîne croissante.
   function Top_Before (Bytes : U8_Ptr; A, B : Top) return Boolean is
   begin
      if A.Count /= B.Count then
         return A.Count > B.Count;
      end if;
      if A.Ikey /= B.Ikey then
         return A.Ikey < B.Ikey;
      end if;
      return Bytes (A.Ref .. A.Ref + I64 (A.Len) - 1) < Bytes (B.Ref .. B.Ref + I64 (B.Len) - 1);
   end Top_Before;

   procedure Top_Add (T : in out Top10; Bytes : U8_Ptr; X : Top) is
      I : Natural;
   begin
      if T.N = 10 then
         if not Top_Before (Bytes, X, T.T (9)) then
            return;
         end if;
         I := 9;
      else
         I := T.N;
         T.N := T.N + 1;
      end if;
      while I > 0 and then Top_Before (Bytes, X, T.T (I - 1)) loop
         T.T (I) := T.T (I - 1);
         I := I - 1;
      end loop;
      T.T (I) := X;
   end Top_Add;

   --  ================================================================================================ T1 (TPC-H Q1)
   T1_Ship, T1_Rf, T1_Ls, T1_Qty, T1_Ext, T1_Disc, T1_Tax : Col;
   T1_Cut : I32;
   T1_Agg : array (0 .. MAXT - 1) of Agg1_Array;

   --  Les trois primitives de T1 sur un vecteur : prix remisé, prix taxé, groupe.
   procedure T1_Expr (N : I64; Ext, Disc, Tax, Rf, Ls : I32_Vec; X, Y : in out I64_Vec; G : in out I32_Vec) is
   begin
      for I in 0 .. N - 1 loop
         X (I) := I64 (Ext (I)) * I64 (100 - Disc (I));
      end loop;
      for I in 0 .. N - 1 loop
         Y (I) := X (I) * I64 (100 + Tax (I));
      end loop;
      for I in 0 .. N - 1 loop
         G (I) := Rf (I) * 2 + Ls (I);
      end loop;
   end T1_Expr;

   procedure T1_Task (Tid : Natural) is
      S : constant Scratch_Ptr := Scr (Tid);
      Agg : Agg1_Array := [others => (others => 0)];
      B, St, N, Count : I64;
      Whole : Boolean;
   begin
      loop
         B := Take;
         exit when B < 0;
         if T1_Ship.Dir (B).Lo <= I64 (T1_Cut) then  --  sinon : bloc exclu par sa carte de zones
            Whole := T1_Ship.Dir (B).Hi <= I64 (T1_Cut);  --  bloc retenu en entier : le filtre n'est pas évalué
            Count := I64 (T1_Ship.Dir (B).Count);
            St := 0;
            while St < Count loop
               N := I64'Min (Count - St, VEC);
               Unpack (T1_Rf, B, St, N, S.A);
               Unpack (T1_Ls, B, St, N, S.B);
               Unpack (T1_Qty, B, St, N, S.C);
               Unpack (T1_Ext, B, St, N, S.D);
               Unpack (T1_Disc, B, St, N, S.E);
               Unpack (T1_Tax, B, St, N, S.F);
               T1_Expr (N, S.D, S.E, S.F, S.A, S.B, S.X, S.Y, S.G);
               if not Whole then
                  Unpack (T1_Ship, B, St, N, S.Pos);
               end if;
               T1_Aggregate (Agg, S.G, S.C, S.D, S.E, S.X, S.Y, not Whole, S.Pos, T1_Cut, N, S.Sel);
               St := St + VEC;
            end loop;
         end if;
      end loop;
      T1_Agg (Tid) := Agg;
   end T1_Task;

   procedure T1_Open is
   begin
      T1_Ship := Col_Open ("lineitem", "l_shipdate");
      T1_Rf := Col_Open ("lineitem", "l_returnflag");
      T1_Ls := Col_Open ("lineitem", "l_linestatus");
      T1_Qty := Col_Open ("lineitem", "l_quantity");
      T1_Ext := Col_Open ("lineitem", "l_extendedprice");
      T1_Disc := Col_Open ("lineitem", "l_discount");
      T1_Tax := Col_Open ("lineitem", "l_tax");
      T1_Cut := Days_From_Civil (1998, 9, 2);
   end T1_Open;

   procedure T1_Run is
      A : Agg1;
      Off, Len : I64;
   begin
      Counter_Set (T1_Ship.Nblocks);
      Run (T1_Task'Access);
      for G in 0 .. 5 loop
         A := (others => 0);
         for T in 0 .. NT - 1 loop
            declare
               X : Agg1 renames T1_Agg (T) (G);
            begin
               A.Qty := A.Qty + X.Qty;
               A.Base := A.Base + X.Base;
               A.Disc_Price := A.Disc_Price + X.Disc_Price;
               A.Charge := A.Charge + X.Charge;
               A.Disc := A.Disc + X.Disc;
               A.Count := A.Count + X.Count;
            end;
         end loop;
         if A.Count /= 0 then
            Dict_Entry (T1_Rf, I64 (G / 2), Off, Len);
            Out_Bytes (T1_Rf.Aux, Off, Len);
            Out_Str ("|");
            Dict_Entry (T1_Ls, I64 (G mod 2), Off, Len);
            Out_Bytes (T1_Ls.Aux, Off, Len);
            Out_Str ("|" & Img (A.Qty) & "|" & Img (A.Base) & "|" & Img (A.Disc_Price) & "|" & Img (A.Charge) & "|"
                     & Img (A.Disc) & "|" & Img (A.Count) & ASCII.LF);
         end if;
      end loop;
   end T1_Run;

   --  ================================================================================================ T6 (TPC-H Q6)
   T6_Ship, T6_Disc, T6_Qty, T6_Ext : Col;
   T6_Lo, T6_Hi : I32;
   type Padded is array (0 .. 7) of I64;
   T6_Sum : array (0 .. MAXT - 1) of Padded;

   procedure T6_Task (Tid : Natural) is
      S : constant Scratch_Ptr := Scr (Tid);
      Sum : I64 := 0;
      B, St, N, Count, K, K2, K3 : I64;
   begin
      loop
         B := Take;
         exit when B < 0;
         if T6_Ship.Dir (B).Hi >= I64 (T6_Lo) and then T6_Ship.Dir (B).Lo < I64 (T6_Hi) then
            Count := I64 (T6_Ship.Dir (B).Count);
            St := 0;
            while St < Count loop
               N := I64'Min (Count - St, VEC);
               Unpack (T6_Ship, B, St, N, S.A);
               K := Sel_Between (S.A, N, T6_Lo, T6_Hi - 1, St, S.Pos);
               if K > 0 then
                  Unpack_Sel (T6_Disc, B, S.Pos, K, S.B, S.Tmp);
                  K2 := Keep_Between (S.B, S.Pos, S.B, K, 5, 7, S.Sel, S.C);
                  if K2 > 0 then
                     Unpack_Sel (T6_Qty, B, S.Sel, K2, S.D, S.Tmp);
                     K3 := Keep_Between (S.D, S.Sel, S.C, K2, I32'First, 2399, S.Sel2, S.E);
                     if K3 > 0 then
                        Unpack_Sel (T6_Ext, B, S.Sel2, K3, S.F, S.Tmp);
                        for I in 0 .. K3 - 1 loop
                           Sum := Sum + I64 (S.F (I)) * I64 (S.E (I));
                        end loop;
                     end if;
                  end if;
               end if;
               St := St + VEC;
            end loop;
         end if;
      end loop;
      T6_Sum (Tid) (0) := Sum;
   end T6_Task;

   procedure T6_Open is
   begin
      T6_Ship := Col_Open ("lineitem", "l_shipdate");
      T6_Disc := Col_Open ("lineitem", "l_discount");
      T6_Qty := Col_Open ("lineitem", "l_quantity");
      T6_Ext := Col_Open ("lineitem", "l_extendedprice");
      T6_Lo := Days_From_Civil (1994, 1, 1);
      T6_Hi := Days_From_Civil (1995, 1, 1);
   end T6_Open;

   procedure T6_Run is
      Sum : I64 := 0;
   begin
      Counter_Set (T6_Ship.Nblocks);
      Run (T6_Task'Access);
      for T in 0 .. NT - 1 loop
         Sum := Sum + T6_Sum (T) (0);
      end loop;
      Out_Str (Img (Sum) & ASCII.LF);
   end T6_Run;

   --  ================================================================================================ T9 (TPC-H Q9)
   --  1. part : noms qui contiennent « green » -> ensemble de pièces (table et filtre de Bloom) ;
   --  2. partsupp : lignes de ces pièces -> (pièce, fournisseur) -> coût ; 3. supplier -> nation ;
   --  4. lineitem : lignes de ces pièces, montant et nation, réparties par commande ;
   --  5. orders : (commande, date) réparties de même ; 6. par partition : table des lignes de lineitem, sondée par
   --     les commandes ; agrégat par nation et année.
   T9_P_Partkey, T9_P_Name, T9_Ps_Partkey, T9_Ps_Suppkey, T9_Ps_Cost, T9_S_Suppkey, T9_S_Nationkey, T9_N_Nationkey,
   T9_N_Name, T9_L_Partkey, T9_L_Suppkey, T9_L_Orderkey, T9_L_Qty, T9_L_Ext, T9_L_Disc, T9_O_Orderkey,
   T9_O_Orderdate : Col;
   T9_Part, T9_Ps, T9_Supp : Map;
   T9_Agg : array (0 .. MAXT - 1) of Map;
   T9_Fpart : Bloom;

   procedure T9_Part_Task (Tid : Natural) is
      S : constant Scratch_Ptr := Scr (Tid);
      B, Nbytes, K, I, N : I64;
   begin
      List_Init (L1 (Tid), Tid);
      loop
         B := Take;
         exit when B < 0;
         Nbytes := Block_Lengths (T9_P_Name, B, S.Len);
         K := Search_Block (T9_P_Name.Aux, T9_P_Name.Dir (B).Aux_Off, Nbytes, S.Len, "green", S.Rows);
         I := 0;
         while I < K loop
            N := I64'Min (K - I, VEC);
            Unpack_Sel (T9_P_Partkey, B, S.Rows (I .. I + N - 1), N, S.A, S.Tmp);
            for J in 0 .. N - 1 loop
               List_Push (L1 (Tid), I64 (S.A (J)));
            end loop;
            I := I + VEC;
         end loop;
      end loop;
   end T9_Part_Task;

   --  Positions (dans le bloc) et clés des lignes d'un vecteur dont la clé est dans la table, derrière son filtre.
   function Semi (F : Bloom; M : Map; Key : I32_Vec; N, St : I64; Pos, Outp : in out I32_Vec) return I64 is
      K : I64 := 0;
      H : U64;
   begin
      for I in 0 .. N - 1 loop
         H := Hash_Key (I64 (Key (I)));
         if Bloom_Test (F, H) and then Map_Find_H (M, I64 (Key (I)), H) >= 0 then
            Pos (K) := I32 (St + I);
            Outp (K) := Key (I);
            K := K + 1;
         end if;
      end loop;
      return K;
   end Semi;

   procedure T9_Ps_Task (Tid : Natural) is
      S : constant Scratch_Ptr := Scr (Tid);
      B, St, N, Count, K : I64;
   begin
      List_Init (L1 (Tid), Tid);
      List_Init (L2 (Tid), Tid);
      loop
         B := Take;
         exit when B < 0;
         Count := I64 (T9_Ps_Partkey.Dir (B).Count);
         St := 0;
         while St < Count loop
            N := I64'Min (Count - St, VEC);
            Unpack (T9_Ps_Partkey, B, St, N, S.A);
            K := Semi (T9_Fpart, T9_Part, S.A, N, St, S.Pos, S.B);
            if K > 0 then
               Unpack_Sel (T9_Ps_Suppkey, B, S.Pos, K, S.C, S.Tmp);
               Unpack_Sel (T9_Ps_Cost, B, S.Pos, K, S.D, S.Tmp);
               for I in 0 .. K - 1 loop
                  List_Push (L1 (Tid), I64 (S.B (I)) * 2 ** 32 + I64 (S.C (I)));
                  List_Push (L2 (Tid), I64 (S.D (I)));
               end loop;
            end if;
            St := St + VEC;
         end loop;
      end loop;
   end T9_Ps_Task;

   procedure T9_Line_Task (Tid : Natural) is
      S : constant Scratch_Ptr := Scr (Tid);
      P : Parts renames Parts1 (Tid);
      B, St, N, Count, K, Cost, Nation : I64;
   begin
      Parts_Init (P, Tid, 16);
      loop
         B := Take;
         exit when B < 0;
         Count := I64 (T9_L_Partkey.Dir (B).Count);
         St := 0;
         while St < Count loop
            N := I64'Min (Count - St, VEC);
            Unpack (T9_L_Partkey, B, St, N, S.A);
            K := Semi (T9_Fpart, T9_Part, S.A, N, St, S.Pos, S.B);
            if K > 0 then
               Unpack_Sel (T9_L_Suppkey, B, S.Pos, K, S.C, S.Tmp);
               Unpack_Sel (T9_L_Orderkey, B, S.Pos, K, S.D, S.Tmp);
               Unpack_Sel (T9_L_Qty, B, S.Pos, K, S.E, S.Tmp);
               Unpack_Sel (T9_L_Ext, B, S.Pos, K, S.F, S.Tmp);
               Unpack_Sel (T9_L_Disc, B, S.Pos, K, S.G, S.Tmp);
               if Special then  --  les cases des deux tables sont préchargées pour tout le vecteur
                  for I in 0 .. K - 1 loop
                     Prefetch (T9_Ps.Cells (I64 (Hash_Key (I64 (S.B (I)) * 2 ** 32 + I64 (S.C (I)))
                                                 and U64 (T9_Ps.Mask)))'Address);
                     Prefetch (T9_Supp.Cells (I64 (Hash_Key (I64 (S.C (I))) and U64 (T9_Supp.Mask)))'Address);
                  end loop;
               end if;
               for I in 0 .. K - 1 loop
                  Cost := T9_Ps.Cells (Map_Find (T9_Ps, I64 (S.B (I)) * 2 ** 32 + I64 (S.C (I)))).Val;
                  Nation := T9_Supp.Cells (Map_Find (T9_Supp, I64 (S.C (I)))).Val;
                  To_T9 (Parts_Push (P, Part_Of (Hash_Key (I64 (S.D (I)))))) (0) :=
                    (Okey => S.D (I), Nation => I32 (Nation),
                     Amount => I64 (S.F (I)) * I64 (100 - S.G (I)) - Cost * I64 (S.E (I)));
               end loop;
            end if;
            St := St + VEC;
         end loop;
      end loop;
      Parts_Close (P);
   end T9_Line_Task;

   procedure T9_Orders_Task (Tid : Natural) is
      S : constant Scratch_Ptr := Scr (Tid);
      P : Parts renames Parts2 (Tid);
      B, St, N, Count : I64;
   begin
      Parts_Init (P, Tid, 8);
      loop
         B := Take;
         exit when B < 0;
         Count := I64 (T9_O_Orderkey.Dir (B).Count);
         St := 0;
         while St < Count loop
            N := I64'Min (Count - St, VEC);
            Unpack (T9_O_Orderkey, B, St, N, S.A);
            Unpack (T9_O_Orderdate, B, St, N, S.B);
            Hash_Ints (N, S.A, S.H);
            for I in 0 .. N - 1 loop
               To_Pair (Parts_Push (P, Part_Of (S.H (I)))) (0) := (Key => S.A (I), Val => S.B (I));
            end loop;
            St := St + VEC;
         end loop;
      end loop;
      Parts_Close (P);
   end T9_Orders_Task;

   procedure T9_Join_Task (Tid : Natural) is
      Agg : Map renames T9_Agg (Tid);
      K, N, I, C, Year, Cnt : I64;
      Q : I32;
      Ch : Address;
      Fresh : Boolean;
   begin
      Map_Init (Agg, Tid, 1024);
      loop
         K := Take;
         exit when K < 0;
         N := Parts_Count (Natural (K));
         if N > 0 then
            declare
               Tu : constant T9_Tuple_Ptr := To_T9 (Arena_Alloc (Arenas (Tid), N * 16));
               Chain : constant I32_Ptr := To_I32 (Arena_Alloc (Arenas (Tid), N * 4));
               M : Map;  --  commande -> rang de son dernier tuple ; Chain chaîne les tuples d'une même commande
            begin
               Map_Init (M, Tid, Pow2_For (N));
               I := 0;
               for T in 0 .. NT - 1 loop
                  Ch := Parts1 (T).Head (Natural (K));
                  while Ch /= Null_Address loop
                     declare
                        Src : constant T9_Tuple_Ptr := To_T9 (Ch + 64);
                     begin
                        Cnt := I64 (To_Chunk (Ch).Used) / 16;
                        for J in 0 .. Cnt - 1 loop
                           C := Map_Upsert (M, I64 (Src (J).Okey), Fresh);
                           Tu (I) := Src (J);
                           Chain (I) := (if Fresh then -1 else I32 (M.Cells (C).Val));
                           M.Cells (C).Val := I;
                           I := I + 1;
                        end loop;
                     end;
                     Ch := To_Chunk (Ch).Next;
                  end loop;
               end loop;
               for T in 0 .. NT - 1 loop
                  Ch := Parts2 (T).Head (Natural (K));
                  while Ch /= Null_Address loop
                     declare
                        Ord : constant Pair_Ptr := To_Pair (Ch + 64);
                     begin
                        Cnt := I64 (To_Chunk (Ch).Used) / 8;
                        for J in 0 .. Cnt - 1 loop
                           if Special and then J + AHEAD < Cnt then
                              Prefetch (M.Cells (I64 (Hash_Key (I64 (Ord (J + AHEAD).Key)) and U64 (M.Mask)))'Address);
                           end if;
                           C := Map_Find (M, I64 (Ord (J).Key));
                           if C >= 0 then
                              Year := Year_Of (Ord (J).Val);
                              Q := I32 (M.Cells (C).Val);
                              while Q >= 0 loop
                                 C := Map_Upsert (Agg, I64 (Tu (I64 (Q)).Nation) * 2 ** 16 + Year, Fresh);
                                 Agg.Cells (C).Val := Agg.Cells (C).Val + Tu (I64 (Q)).Amount;
                                 Q := Chain (I64 (Q));
                              end loop;
                           end if;
                        end loop;
                     end;
                     Ch := To_Chunk (Ch).Next;
                  end loop;
               end loop;
            end;
         end if;
      end loop;
   end T9_Join_Task;

   procedure T9_Open is
   begin
      T9_P_Partkey := Col_Open ("part", "p_partkey");
      T9_P_Name := Col_Open ("part", "p_name");
      T9_Ps_Partkey := Col_Open ("partsupp", "ps_partkey");
      T9_Ps_Suppkey := Col_Open ("partsupp", "ps_suppkey");
      T9_Ps_Cost := Col_Open ("partsupp", "ps_supplycost");
      T9_S_Suppkey := Col_Open ("supplier", "s_suppkey");
      T9_S_Nationkey := Col_Open ("supplier", "s_nationkey");
      T9_N_Nationkey := Col_Open ("nation", "n_nationkey");
      T9_N_Name := Col_Open ("nation", "n_name");
      T9_L_Partkey := Col_Open ("lineitem", "l_partkey");
      T9_L_Suppkey := Col_Open ("lineitem", "l_suppkey");
      T9_L_Orderkey := Col_Open ("lineitem", "l_orderkey");
      T9_L_Qty := Col_Open ("lineitem", "l_quantity");
      T9_L_Ext := Col_Open ("lineitem", "l_extendedprice");
      T9_L_Disc := Col_Open ("lineitem", "l_discount");
      T9_O_Orderkey := Col_Open ("orders", "o_orderkey");
      T9_O_Orderdate := Col_Open ("orders", "o_orderdate");
   end T9_Open;

   type T9_Row is record
      Name, Len, Year, Sum : I64;
   end record;
   type T9_Row_Vec is array (I64 range 0 .. BIG) of T9_Row;
   type T9_Row_Ptr is access all T9_Row_Vec;
   function To_T9_Rows is new Ada.Unchecked_Conversion (Address, T9_Row_Ptr);

   --  Ordre des lignes de T9 : nom de la nation, puis année décroissante.
   function T9_Before (A, B : T9_Row) return Boolean is
      Bytes : constant U8_Ptr := T9_N_Name.Aux;
   begin
      if A.Name /= B.Name then  --  noms distincts : entrées distinctes du dictionnaire
         return Bytes (A.Name .. A.Name + A.Len - 1) < Bytes (B.Name .. B.Name + B.Len - 1);
      end if;
      return A.Year > B.Year;
   end T9_Before;

   procedure T9_Run is
      S : constant Scratch_Ptr := Scr (0);
      Total, Nat : Map;
      N, C, Count, St, M, Nr, I : I64;
      Fresh : Boolean;
      Rows : T9_Row_Ptr;
      Row : T9_Row;
   begin
      Counter_Set (T9_P_Name.Nblocks);
      Run (T9_Part_Task'Access);
      N := 0;
      for T in 0 .. NT - 1 loop
         N := N + L1 (T).N;
      end loop;
      Map_Init (T9_Part, 0, Pow2_For (N));
      Bloom_Init (T9_Fpart, 0, N);
      for T in 0 .. NT - 1 loop
         for J in 0 .. L1 (T).N - 1 loop
            C := Map_Upsert (T9_Part, L1 (T).V (J), Fresh);
            Bloom_Add (T9_Fpart, Hash_Key (L1 (T).V (J)));
         end loop;
      end loop;
      Counter_Set (T9_Ps_Partkey.Nblocks);
      Run (T9_Ps_Task'Access);
      N := 0;
      for T in 0 .. NT - 1 loop
         N := N + L1 (T).N;
      end loop;
      Map_Init (T9_Ps, 0, Pow2_For (N));
      for T in 0 .. NT - 1 loop
         for J in 0 .. L1 (T).N - 1 loop
            C := Map_Upsert (T9_Ps, L1 (T).V (J), Fresh);
            T9_Ps.Cells (C).Val := L2 (T).V (J);
         end loop;
      end loop;
      Map_Init (T9_Supp, 0, Pow2_For (T9_S_Suppkey.Nrows));
      for B in 0 .. T9_S_Suppkey.Nblocks - 1 loop
         Count := I64 (T9_S_Suppkey.Dir (B).Count);
         St := 0;
         while St < Count loop
            M := I64'Min (Count - St, VEC);
            Unpack (T9_S_Suppkey, B, St, M, S.A);
            Unpack (T9_S_Nationkey, B, St, M, S.B);
            for J in 0 .. M - 1 loop
               C := Map_Upsert (T9_Supp, I64 (S.A (J)), Fresh);
               T9_Supp.Cells (C).Val := I64 (S.B (J));
            end loop;
            St := St + VEC;
         end loop;
      end loop;
      Counter_Set (T9_L_Partkey.Nblocks);
      Run (T9_Line_Task'Access);
      Counter_Set (T9_O_Orderkey.Nblocks);
      Run (T9_Orders_Task'Access);
      Counter_Set (NPART);
      Run (T9_Join_Task'Access);
      --  fusion ; nation -> nom ; tri par nom puis année décroissante
      Map_Init (Total, 0, 1024);
      for T in 0 .. NT - 1 loop
         for J in 0 .. T9_Agg (T).Mask loop
            if T9_Agg (T).Cells (J).Key /= -1 then
               C := Map_Upsert (Total, T9_Agg (T).Cells (J).Key, Fresh);
               Total.Cells (C).Val := Total.Cells (C).Val + T9_Agg (T).Cells (J).Val;
            end if;
         end loop;
      end loop;
      Map_Init (Nat, 0, 64);
      Unpack (T9_N_Nationkey, 0, 0, T9_N_Nationkey.Nrows, S.A);
      Unpack (T9_N_Name, 0, 0, T9_N_Name.Nrows, S.B);
      for J in 0 .. T9_N_Nationkey.Nrows - 1 loop
         C := Map_Upsert (Nat, I64 (S.A (J)), Fresh);
         Nat.Cells (C).Val := I64 (S.B (J));
      end loop;
      Rows := To_T9_Rows (Arena_Alloc (Arenas (0), (Total.Count + 1) * 32));
      Nr := 0;
      for J in 0 .. Total.Mask loop
         if Total.Cells (J).Key /= -1 then
            C := Map_Find (Nat, Total.Cells (J).Key / 2 ** 16);
            Dict_Entry (T9_N_Name, Nat.Cells (C).Val, Row.Name, Row.Len);
            Row.Year := Total.Cells (J).Key mod 2 ** 16;
            Row.Sum := Total.Cells (J).Val;
            I := Nr;  --  tri par insertion : quelques centaines de lignes
            while I > 0 and then T9_Before (Row, Rows (I - 1)) loop
               Rows (I) := Rows (I - 1);
               I := I - 1;
            end loop;
            Rows (I) := Row;
            Nr := Nr + 1;
         end if;
      end loop;
      for J in 0 .. Nr - 1 loop
         Out_Bytes (T9_N_Name.Aux, Rows (J).Name, Rows (J).Len);
         Out_Str ("|" & Img (Rows (J).Year) & "|" & Img (Rows (J).Sum) & ASCII.LF);
      end loop;
   end T9_Run;

   --  ================================================================================================ T18 (TPC-H Q18)
   T18_L_Orderkey, T18_L_Qty, T18_O_Orderkey, T18_O_Custkey, T18_O_Orderdate, T18_O_Totalprice, T18_C_Custkey,
   T18_C_Name : Col;
   T18_Big, T18_Cust : Map;
   T18_Sums : array (0 .. MAXT - 1) of Map;
   T18_Fbig, T18_Fcust : Bloom;

   procedure T18_Scatter_Task (Tid : Natural) is  --  lineitem réparti par commande
      S : constant Scratch_Ptr := Scr (Tid);
      P : Parts renames Parts1 (Tid);
      B, St, N, Count : I64;
   begin
      Parts_Init (P, Tid, 8);
      loop
         B := Take;
         exit when B < 0;
         Count := I64 (T18_L_Orderkey.Dir (B).Count);
         St := 0;
         while St < Count loop
            N := I64'Min (Count - St, VEC);
            Unpack (T18_L_Orderkey, B, St, N, S.A);
            Unpack (T18_L_Qty, B, St, N, S.B);
            Hash_Ints (N, S.A, S.H);
            for I in 0 .. N - 1 loop
               To_Pair (Parts_Push (P, Part_Of (S.H (I)))) (0) := (Key => S.A (I), Val => S.B (I));
            end loop;
            St := St + VEC;
         end loop;
      end loop;
      Parts_Close (P);
   end T18_Scatter_Task;

   procedure T18_Agg_Task (Tid : Natural) is  --  une partition : somme par commande ; garde celles de plus de 300
      K, C, Cnt : I64;
      Ch : Address;
      Fresh : Boolean;
      M : Map;
   begin
      List_Init (L1 (Tid), Tid);
      loop
         K := Take;
         exit when K < 0;
         Map_Init (M, Tid, Pow2_Start (Parts_Count (Natural (K))));
         for T in 0 .. NT - 1 loop
            Ch := Parts1 (T).Head (Natural (K));
            while Ch /= Null_Address loop
               declare
                  Tu : constant Pair_Ptr := To_Pair (Ch + 64);
               begin
                  Cnt := I64 (To_Chunk (Ch).Used) / 8;
                  for J in 0 .. Cnt - 1 loop
                     if Special and then J + AHEAD < Cnt then
                        Prefetch (M.Cells (I64 (Hash_Key (I64 (Tu (J + AHEAD).Key)) and U64 (M.Mask)))'Address);
                     end if;
                     C := Map_Upsert (M, I64 (Tu (J).Key), Fresh);
                     M.Cells (C).Val := M.Cells (C).Val + I64 (Tu (J).Val);
                  end loop;
               end;
               Ch := To_Chunk (Ch).Next;
            end loop;
         end loop;
         for J in 0 .. M.Mask loop
            if M.Cells (J).Key /= -1 and then M.Cells (J).Val > 30000 then
               List_Push (L1 (Tid), M.Cells (J).Key);
            end if;
         end loop;
      end loop;
   end T18_Agg_Task;

   procedure T18_Orders_Task (Tid : Natural) is  --  commandes retenues : client, date, prix
      S : constant Scratch_Ptr := Scr (Tid);
      B, St, N, Count, K : I64;
   begin
      List_Init (L1 (Tid), Tid);
      List_Init (L2 (Tid), Tid);
      List_Init (L3 (Tid), Tid);
      List_Init (L4 (Tid), Tid);
      loop
         B := Take;
         exit when B < 0;
         Count := I64 (T18_O_Orderkey.Dir (B).Count);
         St := 0;
         while St < Count loop
            N := I64'Min (Count - St, VEC);
            Unpack (T18_O_Orderkey, B, St, N, S.A);
            K := Semi (T18_Fbig, T18_Big, S.A, N, St, S.Pos, S.B);
            if K > 0 then
               Unpack_Sel (T18_O_Custkey, B, S.Pos, K, S.C, S.Tmp);
               Unpack_Sel (T18_O_Orderdate, B, S.Pos, K, S.D, S.Tmp);
               Unpack_Sel (T18_O_Totalprice, B, S.Pos, K, S.E, S.Tmp);
               for I in 0 .. K - 1 loop
                  List_Push (L1 (Tid), I64 (S.B (I)));
                  List_Push (L2 (Tid), I64 (S.C (I)));
                  List_Push (L3 (Tid), I64 (S.D (I)));
                  List_Push (L4 (Tid), I64 (S.E (I)));
               end loop;
            end if;
            St := St + VEC;
         end loop;
      end loop;
   end T18_Orders_Task;

   procedure T18_Cust_Task (Tid : Natural) is  --  clients de ces commandes : position et longueur de leur nom
      S : constant Scratch_Ptr := Scr (Tid);
      B, St, N, Count, Pos : I64;
      H : U64;
   begin
      List_Init (L1 (Tid), Tid);
      List_Init (L2 (Tid), Tid);
      List_Init (L3 (Tid), Tid);
      loop
         B := Take;
         exit when B < 0;
         Count := I64 (T18_C_Custkey.Dir (B).Count);
         Pos := T18_C_Name.Dir (B).Aux_Off;
         St := 0;
         while St < Count loop
            N := I64'Min (Count - St, VEC);
            Unpack (T18_C_Custkey, B, St, N, S.A);
            Unpack (T18_C_Name, B, St, N, S.B);
            for I in 0 .. N - 1 loop
               H := Hash_Key (I64 (S.A (I)));
               if Bloom_Test (T18_Fcust, H) and then Map_Find_H (T18_Cust, I64 (S.A (I)), H) >= 0 then
                  List_Push (L1 (Tid), I64 (S.A (I)));
                  List_Push (L2 (Tid), Pos);
                  List_Push (L3 (Tid), I64 (S.B (I)));
               end if;
               Pos := Pos + I64 (S.B (I));
            end loop;
            St := St + VEC;
         end loop;
      end loop;
   end T18_Cust_Task;

   procedure T18_Sum_Task (Tid : Natural) is  --  lineitem des commandes retenues : somme des quantités
      S : constant Scratch_Ptr := Scr (Tid);
      M : Map renames T18_Sums (Tid);
      B, St, N, Count, K, C : I64;
      Fresh : Boolean;
   begin
      Map_Init (M, Tid, 1024);
      loop
         B := Take;
         exit when B < 0;
         Count := I64 (T18_L_Orderkey.Dir (B).Count);
         St := 0;
         while St < Count loop
            N := I64'Min (Count - St, VEC);
            Unpack (T18_L_Orderkey, B, St, N, S.A);
            K := Semi (T18_Fbig, T18_Big, S.A, N, St, S.Pos, S.B);
            if K > 0 then
               Unpack_Sel (T18_L_Qty, B, S.Pos, K, S.C, S.Tmp);
               for I in 0 .. K - 1 loop
                  C := Map_Upsert (M, I64 (S.B (I)), Fresh);
                  M.Cells (C).Val := M.Cells (C).Val + I64 (S.C (I));
               end loop;
            end if;
            St := St + VEC;
         end loop;
      end loop;
   end T18_Sum_Task;

   procedure T18_Open is
   begin
      T18_L_Orderkey := Col_Open ("lineitem", "l_orderkey");
      T18_L_Qty := Col_Open ("lineitem", "l_quantity");
      T18_O_Orderkey := Col_Open ("orders", "o_orderkey");
      T18_O_Custkey := Col_Open ("orders", "o_custkey");
      T18_O_Orderdate := Col_Open ("orders", "o_orderdate");
      T18_O_Totalprice := Col_Open ("orders", "o_totalprice");
      T18_C_Custkey := Col_Open ("customer", "c_custkey");
      T18_C_Name := Col_Open ("customer", "c_name");
   end T18_Open;

   type T18_Row is record
      Okey, Cust, Date, Price, Sum, Name, Len : I64;
   end record;
   type T18_Row_Vec is array (I64 range 0 .. BIG) of T18_Row;
   type T18_Row_Ptr is access all T18_Row_Vec;
   function To_T18_Rows is new Ada.Unchecked_Conversion (Address, T18_Row_Ptr);

   function T18_Before (A, B : T18_Row) return Boolean is  --  prix décroissant, date, commande
   begin
      if A.Price /= B.Price then
         return A.Price > B.Price;
      end if;
      if A.Date /= B.Date then
         return A.Date < B.Date;
      end if;
      return A.Okey < B.Okey;
   end T18_Before;

   procedure T18_Run is
      N, C, Nr, I, J : I64;
      Fresh : Boolean;
      Rows : T18_Row_Ptr;
      Row : T18_Row;
      Name : Map;  --  client -> rang dans les listes des fils
      Pos, Len : List;
   begin
      --  1. et 2. agrégation de lineitem par commande ; 3. commandes de plus de 300 unités
      Counter_Set (T18_L_Orderkey.Nblocks);
      Run (T18_Scatter_Task'Access);
      Counter_Set (NPART);
      Run (T18_Agg_Task'Access);
      N := 0;
      for T in 0 .. NT - 1 loop
         N := N + L1 (T).N;
      end loop;
      Map_Init (T18_Big, 0, Pow2_For (N));
      Bloom_Init (T18_Fbig, 0, N);
      for T in 0 .. NT - 1 loop
         for Q in 0 .. L1 (T).N - 1 loop
            C := Map_Upsert (T18_Big, L1 (T).V (Q), Fresh);
            Bloom_Add (T18_Fbig, Hash_Key (L1 (T).V (Q)));
         end loop;
      end loop;
      --  4. leurs lignes dans orders
      Counter_Set (T18_O_Orderkey.Nblocks);
      Run (T18_Orders_Task'Access);
      Rows := To_T18_Rows (Arena_Alloc (Arenas (0), (N + 1) * 56));
      Nr := 0;
      Map_Init (T18_Cust, 0, Pow2_For (N));
      Bloom_Init (T18_Fcust, 0, N);
      for T in 0 .. NT - 1 loop
         for Q in 0 .. L1 (T).N - 1 loop
            Rows (Nr) := (L1 (T).V (Q), L2 (T).V (Q), L3 (T).V (Q), L4 (T).V (Q), 0, 0, 0);
            Nr := Nr + 1;
            C := Map_Upsert (T18_Cust, L2 (T).V (Q), Fresh);
            Bloom_Add (T18_Fcust, Hash_Key (L2 (T).V (Q)));
         end loop;
      end loop;
      --  5. leurs clients ; 6. leurs lignes dans lineitem
      Counter_Set (T18_C_Custkey.Nblocks);
      Run (T18_Cust_Task'Access);
      Map_Init (Name, 0, Pow2_For (N));
      List_Init (Pos, 0);
      List_Init (Len, 0);
      for T in 0 .. NT - 1 loop
         for Q in 0 .. L1 (T).N - 1 loop
            C := Map_Upsert (Name, L1 (T).V (Q), Fresh);
            Name.Cells (C).Val := Pos.N;
            List_Push (Pos, L2 (T).V (Q));
            List_Push (Len, L3 (T).V (Q));
         end loop;
      end loop;
      Counter_Set (T18_L_Orderkey.Nblocks);
      Run (T18_Sum_Task'Access);
      for Q in 0 .. Nr - 1 loop
         for T in 0 .. NT - 1 loop
            C := Map_Find (T18_Sums (T), Rows (Q).Okey);
            if C >= 0 then
               Rows (Q).Sum := Rows (Q).Sum + T18_Sums (T).Cells (C).Val;
            end if;
         end loop;
         J := Name.Cells (Map_Find (Name, Rows (Q).Cust)).Val;
         Rows (Q).Name := Pos.V (J);
         Rows (Q).Len := Len.V (J);
      end loop;
      for Q in 1 .. Nr - 1 loop  --  tri par insertion : quelques centaines de lignes
         Row := Rows (Q);
         I := Q;
         while I > 0 and then T18_Before (Row, Rows (I - 1)) loop
            Rows (I) := Rows (I - 1);
            I := I - 1;
         end loop;
         Rows (I) := Row;
      end loop;
      for Q in 0 .. I64'Min (Nr, 100) - 1 loop
         Out_Bytes (T18_C_Name.Aux, Rows (Q).Name, Rows (Q).Len);
         Out_Str ("|" & Img (Rows (Q).Cust) & "|" & Img (Rows (Q).Okey) & "|" & Img (Rows (Q).Date) & "|"
                  & Img (Rows (Q).Price) & "|" & Img (Rows (Q).Sum) & ASCII.LF);
      end loop;
   end T18_Run;

   --  ================================================================================================ TS (tri de orders)
   --  Ordre : prix décroissant, date, clé de commande. Tuple de 16 octets : clé de tri (écart au prix maximal sur
   --  les bits hauts, date sur les 16 bits bas), puis clé de commande.
   TS_RANKS : constant := 10_000;  --  rangs par ligne du résultat
   type TS_Tuple is record
      Key, Okey : I64;
   end record with Convention => C;
   type TS_Tuples is array (I64 range <>) of TS_Tuple;
   type TS_Tuple_Vec is array (I64 range 0 .. BIG) of TS_Tuple;
   type TS_Tuple_Ptr is access all TS_Tuple_Vec;
   function To_TS is new Ada.Unchecked_Conversion (Address, TS_Tuple_Ptr);
   type TS_Out_T is record  --  par bloc de rangs : somme, dernière ligne
      Sum, Lkey, Lokey : I64_Ptr;
   end record;

   Ts_Price, Ts_Date, Ts_Okey : Col;
   Ts_Pmax, Ts_Total, Ts_Nblocks : I64 := 0;
   Ts_Shift : Natural := 0;                         --  partition : écart au prix maximal décalé de Ts_Shift bits
   Ts_Base : array (0 .. NPART - 1) of I64;         --  rang de départ de chaque partition
   Ts_Out : array (0 .. MAXT - 1) of TS_Out_T;

   procedure TS_Scatter_Task (Tid : Natural) is  --  tuples répartis par plages de prix
      S : constant Scratch_Ptr := Scr (Tid);
      P : Parts renames Parts1 (Tid);
      B, St, N, Count : I64;
   begin
      Parts_Init (P, Tid, 16);
      loop
         B := Take;
         exit when B < 0;
         Count := I64 (Ts_Price.Dir (B).Count);
         St := 0;
         while St < Count loop
            N := I64'Min (Count - St, VEC);
            Unpack (Ts_Price, B, St, N, S.A);
            Unpack (Ts_Date, B, St, N, S.B);
            Unpack (Ts_Okey, B, St, N, S.C);
            for I in 0 .. N - 1 loop
               S.X (I) := Ts_Pmax - I64 (S.A (I));
            end loop;
            for I in 0 .. N - 1 loop
               To_TS (Parts_Push (P, Natural (Shift_Right (As_U64 (S.X (I)), Ts_Shift)))) (0) :=
                 (Key => S.X (I) * 65536 + I64 (S.B (I)), Okey => I64 (S.C (I)));
            end loop;
            St := St + VEC;
         end loop;
      end loop;
      Parts_Close (P);
   end TS_Scatter_Task;

   --  Tri d'une partition (SPEC 4.8), générique : type des éléments et comparaison.
   generic
      type Item is private;
      type Items is array (I64 range <>) of Item;
      with function Before (A, B : Item) return Boolean;
   procedure Quick_Sort (V : in out Items);

   procedure Quick_Sort (V : in out Items) is
      Lo : I64 := V'First;
      N : I64 := V'Length;
      M, L, I, J, Left : I64;
      X, Pivot : Item;
   begin
      while N > 24 loop
         M := Lo + N / 2;
         L := Lo + N - 1;
         if Before (V (M), V (Lo)) then
            X := V (Lo); V (Lo) := V (M); V (M) := X;
         end if;
         if Before (V (L), V (Lo)) then
            X := V (Lo); V (Lo) := V (L); V (L) := X;
         end if;
         if Before (V (L), V (M)) then
            X := V (M); V (M) := V (L); V (L) := X;
         end if;
         Pivot := V (M);
         I := Lo;
         J := L;
         loop
            loop
               I := I + 1;
               exit when not Before (V (I), Pivot);
            end loop;
            loop
               J := J - 1;
               exit when not Before (Pivot, V (J));
            end loop;
            exit when I >= J;
            X := V (I); V (I) := V (J); V (J) := X;
         end loop;
         Left := J + 1 - Lo;  --  les Left premiers sont avant le pivot ou égaux, les autres après ou égaux
         if Left < N - Left then
            Quick_Sort (V (Lo .. Lo + Left - 1));
            Lo := Lo + Left;
            N := N - Left;
         else
            Quick_Sort (V (Lo + Left .. Lo + N - 1));
            N := Left;
         end if;
      end loop;
      for Q in Lo + 1 .. Lo + N - 1 loop
         X := V (Q);
         J := Q;
         while J > Lo and then Before (X, V (J - 1)) loop
            V (J) := V (J - 1);
            J := J - 1;
         end loop;
         V (J) := X;
      end loop;
   end Quick_Sort;

   function TS_Before (A, B : TS_Tuple) return Boolean is
     (A.Key < B.Key or else (A.Key = B.Key and then A.Okey < B.Okey)) with Inline;
   procedure TS_Sort is new Quick_Sort (TS_Tuple, TS_Tuples, TS_Before);

   procedure TS_Sort_Task (Tid : Natural) is  --  une partition : recopiée, triée, puis parcourue avec ses rangs
      Sum : constant I64_Ptr := To_I64 (Arena_Alloc (Arenas (Tid), Ts_Nblocks * 8));
      Lkey : constant I64_Ptr := To_I64 (Arena_Alloc (Arenas (Tid), Ts_Nblocks * 8));
      Lokey : constant I64_Ptr := To_I64 (Arena_Alloc (Arenas (Tid), Ts_Nblocks * 8));
      K, N, I, R, B : I64;
      Ch : Address;
   begin
      Ts_Out (Tid) := (Sum, Lkey, Lokey);
      for Q in 0 .. Ts_Nblocks - 1 loop
         Sum (Q) := 0;
         Lokey (Q) := -1;
      end loop;
      loop
         K := Take;
         exit when K < 0;
         N := Parts_Count (Natural (K));
         if N > 0 then
            declare
               Addr : constant Address := Arena_Alloc (Arenas (Tid), N * 16);
               Tu : TS_Tuples (0 .. N - 1) with Import, Address => Addr;
            begin
               I := 0;
               for T in 0 .. NT - 1 loop
                  Ch := Parts1 (T).Head (Natural (K));
                  while Ch /= Null_Address loop
                     declare
                        Src : constant TS_Tuple_Ptr := To_TS (Ch + 64);
                     begin
                        for Q in 0 .. I64 (To_Chunk (Ch).Used) / 16 - 1 loop
                           Tu (I) := Src (Q);
                           I := I + 1;
                        end loop;
                     end;
                     Ch := To_Chunk (Ch).Next;
                  end loop;
               end loop;
               TS_Sort (Tu);
               R := Ts_Base (Natural (K));  --  rang de la ligne qui précède la partition
               for Q in 0 .. N - 1 loop
                  R := R + 1;
                  B := (R - 1) / TS_RANKS;
                  Sum (B) := Sum (B) + R * (Tu (Q).Okey rem 1000);
                  if R rem TS_RANKS = 0 or else R = Ts_Total then
                     Lkey (B) := Tu (Q).Key;
                     Lokey (B) := Tu (Q).Okey;
                  end if;
               end loop;
            end;
         end if;
      end loop;
   end TS_Sort_Task;

   procedure TS_Open is
      Pmin : I64 := I64'Last;
   begin
      Ts_Price := Col_Open ("orders", "o_totalprice");
      Ts_Date := Col_Open ("orders", "o_orderdate");
      Ts_Okey := Col_Open ("orders", "o_orderkey");
      Ts_Pmax := I64'First;
      for B in 0 .. Ts_Price.Nblocks - 1 loop  --  bornes du prix : cartes de zones
         Pmin := I64'Min (Pmin, Ts_Price.Dir (B).Lo);
         Ts_Pmax := I64'Max (Ts_Pmax, Ts_Price.Dir (B).Hi);
      end loop;
      Ts_Total := Ts_Price.Nrows;
      Ts_Nblocks := (Ts_Total + TS_RANKS - 1) / TS_RANKS;
      Ts_Shift := 0;
      while Shift_Right (As_U64 (Ts_Pmax - Pmin), Ts_Shift) >= NPART loop
         Ts_Shift := Ts_Shift + 1;
      end loop;
   end TS_Open;

   procedure TS_Run is
      Rank : I64 := 0;
      Sum, Key, Okey : I64;
   begin
      Counter_Set (Ts_Price.Nblocks);
      Run (TS_Scatter_Task'Access);
      for K in 0 .. NPART - 1 loop
         Ts_Base (K) := Rank;
         Rank := Rank + Parts_Count (K);
      end loop;
      Counter_Set (NPART);
      Run (TS_Sort_Task'Access);
      for B in 0 .. Ts_Nblocks - 1 loop
         Sum := 0;
         Key := 0;
         Okey := -1;
         for T in 0 .. NT - 1 loop
            Sum := Sum + Ts_Out (T).Sum (B);
            if Ts_Out (T).Lokey (B) >= 0 then
               Key := Ts_Out (T).Lkey (B);
               Okey := Ts_Out (T).Lokey (B);
            end if;
         end loop;
         Out_Str (Img (I64'Min ((B + 1) * TS_RANKS, Ts_Total)) & "|" & Img (Okey) & "|" & Img (Ts_Pmax - Key / 65536)
                  & "|" & Img (Key rem 65536) & "|" & Img (Sum) & ASCII.LF);
      end loop;
   end TS_Run;

   --  ================================================================================================ C4
   C4_Uid : Col;
   C4_Count : array (0 .. MAXT - 1) of Padded;

   procedure C4_Scatter_Task (Tid : Natural) is
      S : constant Scratch_Ptr := Scr (Tid);
      P : Parts renames Parts1 (Tid);
      B, St, N, Count, Off : I64;
   begin
      Parts_Init (P, Tid, 8);
      loop
         B := Take;
         exit when B < 0;
         Count := I64 (C4_Uid.Dir (B).Count);
         Off := C4_Uid.Dir (B).Data_Off / 8;  --  64 bits : valeurs telles quelles
         St := 0;
         while St < Count loop
            N := I64'Min (Count - St, VEC);
            Hash_Longs (N, C4_Uid.Data (Off + St .. Off + St + N - 1), S.H);
            for I in 0 .. N - 1 loop
               To_U64 (Parts_Push (P, Part_Of (S.H (I)))) (0) := C4_Uid.Data (Off + St + I);
            end loop;
            St := St + VEC;
         end loop;
      end loop;
      Parts_Close (P);
   end C4_Scatter_Task;

   procedure C4_Count_Task (Tid : Natural) is
      K, C, Cnt : I64;
      Count : I64 := 0;
      Minus1 : I64 := 0;
      Ch : Address;
      Fresh : Boolean;
      M : Map;
   begin
      loop
         K := Take;
         exit when K < 0;
         Map_Init (M, Tid, Pow2_Start (Parts_Count (Natural (K))));
         for T in 0 .. NT - 1 loop
            Ch := Parts1 (T).Head (Natural (K));
            while Ch /= Null_Address loop
               declare
                  V : constant I64_Ptr := To_I64 (Ch + 64);
               begin
                  Cnt := I64 (To_Chunk (Ch).Used) / 8;
                  for J in 0 .. Cnt - 1 loop
                     if Special and then J + AHEAD < Cnt then
                        Prefetch (M.Cells (I64 (Hash_Key (V (J + AHEAD)) and U64 (M.Mask)))'Address);
                     end if;
                     if V (J) = -1 then  --  la valeur qui marque les cases vides est comptée à part
                        Minus1 := 1;
                     else
                        C := Map_Upsert (M, V (J), Fresh);
                     end if;
                  end loop;
               end;
               Ch := To_Chunk (Ch).Next;
            end loop;
         end loop;
         Count := Count + M.Count;
      end loop;
      C4_Count (Tid) (0) := Count;
      C4_Count (Tid) (1) := Minus1;
   end C4_Count_Task;

   procedure C4_Open is
   begin
      C4_Uid := Col_Open ("hits", "UserID");
   end C4_Open;

   procedure C4_Run is
      Count : I64 := 0;
      Minus1 : I64 := 0;
   begin
      Counter_Set (C4_Uid.Nblocks);
      Run (C4_Scatter_Task'Access);
      Counter_Set (NPART);
      Run (C4_Count_Task'Access);
      for T in 0 .. NT - 1 loop
         Count := Count + C4_Count (T) (0);
         Minus1 := I64'Max (Minus1, C4_Count (T) (1));
      end loop;
      Out_Str (Img (Count + Minus1) & ASCII.LF);
   end C4_Run;

   --  ================================================================================================ agrégations par chaîne
   --  C12, C16, C33, C36 : les lignes retenues sont hachées, réparties, puis agrégées partition par partition ;
   --  chaque fil garde ses dix premiers groupes.
   Cs_Str, Cs_Uid, Cs_Counter, Cs_Date, Cs_Dch, Cs_Refresh : Col;
   Cs_Mode : Natural := 0;  --  12, 16, 33, 36
   Cs_Lo, Cs_Hi : I32 := 0;
   Cs_Top : array (0 .. MAXT - 1) of Top10;

   procedure Cs_Scatter_Task (Tid : Natural) is
      S : constant Scratch_Ptr := Scr (Tid);
      P : Parts renames Parts1 (Tid);
      Bytes : constant U8_Ptr := Cs_Str.Aux;
      Has_Uid : constant Boolean := Cs_Mode = 16;
      B, St, N, Count, Pos, Uoff, K, Kept, I, J : I64;
      H : U64;
   begin
      Parts_Init (P, Tid, 32);
      loop
         B := Take;
         exit when B < 0;
         Count := I64 (Cs_Str.Dir (B).Count);
         if Cs_Mode = 36
           and then (Cs_Counter.Dir (B).Lo > 62 or else Cs_Counter.Dir (B).Hi < 62
                     or else Cs_Date.Dir (B).Hi < I64 (Cs_Lo) or else Cs_Date.Dir (B).Lo > I64 (Cs_Hi))
         then
            Count := 0;  --  cartes de zones : compteur et date
         end if;
         Uoff := (if Has_Uid then Cs_Uid.Dir (B).Data_Off / 8 else 0);
         Pos := Cs_Str.Dir (B).Aux_Off;
         St := 0;
         while St < Count loop
            N := I64'Min (Count - St, VEC);
            Unpack (Cs_Str, B, St, N, S.A);  --  longueurs
            for Q in 0 .. N - 1 loop
               S.X (Q) := Pos;
               Pos := Pos + I64 (S.A (Q));
            end loop;
            if Cs_Mode = 36 then
               Unpack (Cs_Counter, B, St, N, S.B);
               K := Sel_Between (S.B, N, 62, 62, St, S.Pos);
               if K > 0 then
                  Unpack_Sel (Cs_Date, B, S.Pos, K, S.C, S.Tmp);
                  Unpack_Sel (Cs_Dch, B, S.Pos, K, S.D, S.Tmp);
                  Unpack_Sel (Cs_Refresh, B, S.Pos, K, S.E, S.Tmp);
                  Kept := 0;
                  for Q in 0 .. K - 1 loop
                     J := I64 (S.Pos (Q)) - St;
                     S.Sel (Kept) := I32 (J);
                     if S.C (Q) >= Cs_Lo and S.C (Q) <= Cs_Hi and S.D (Q) = 0 and S.E (Q) = 0 and S.A (J) > 0 then
                        Kept := Kept + 1;
                     end if;
                  end loop;
                  K := Kept;
               end if;
            elsif Cs_Mode = 12 then
               K := Sel_Between (S.A, N, 1, I32'Last, 0, S.Sel);
            else
               for Q in 0 .. N - 1 loop
                  S.Sel (Q) := I32 (Q);
               end loop;
               K := N;
            end if;
            for Q in 0 .. K - 1 loop
               I := I64 (S.Sel (Q));
               S.H (Q) := Hash_Bytes (Bytes, S.X (I), S.A (I));
            end loop;
            if Has_Uid then
               for Q in 0 .. K - 1 loop
                  H := Hash64 (S.H (Q) xor (Cs_Uid.Data (Uoff + St + I64 (S.Sel (Q))) * HK2));
                  S.H (Q) := (if H = 0 then 1 else H);
               end loop;
            end if;
            for Q in 0 .. K - 1 loop
               I := I64 (S.Sel (Q));
               To_STuple (Parts_Push (P, Part_Of (S.H (Q)))) (0) :=
                 (Hash => S.H (Q), Ikey => (if Has_Uid then As_I64 (Cs_Uid.Data (Uoff + St + I)) else 0),
                  Ref => S.X (I), Len => S.A (I), Pad => 0);
            end loop;
            St := St + VEC;
         end loop;
      end loop;
      Parts_Close (P);
   end Cs_Scatter_Task;

   procedure Cs_Agg_Task (Tid : Natural) is
      T10 : Top10;
      K, Cnt : I64;
      Ch : Address;
      M : SMap;
   begin
      loop
         K := Take;
         exit when K < 0;
         SMap_Init (M, Tid, Pow2_Start (Parts_Count (Natural (K))), Cs_Str.Aux);
         for T in 0 .. NT - 1 loop
            Ch := Parts1 (T).Head (Natural (K));
            while Ch /= Null_Address loop
               declare
                  Tu : constant STuple_Ptr := To_STuple (Ch + 64);
               begin
                  Cnt := I64 (To_Chunk (Ch).Used) / 32;
                  for J in 0 .. Cnt - 1 loop
                     if Special and then J + AHEAD < Cnt then
                        --  à AHEAD tuples : la case et les octets du tuple ; à mi-distance : les octets de la case
                        Prefetch (M.Cells (I64 (Tu (J + AHEAD).Hash and U64 (M.Mask)))'Address);
                        Prefetch (M.Bytes (Tu (J + AHEAD).Ref)'Address);
                        declare
                           C : SCell renames M.Cells (I64 (Tu (J + AHEAD / 2).Hash and U64 (M.Mask)));
                        begin
                           if C.Hash = Tu (J + AHEAD / 2).Hash then
                              Prefetch (M.Bytes (C.Ref)'Address);
                           end if;
                        end;
                     end if;
                     SMap_Add (M, Tu (J).Hash, Tu (J).Ikey, Tu (J).Ref, Tu (J).Len);
                  end loop;
               end;
               Ch := To_Chunk (Ch).Next;
            end loop;
         end loop;
         for J in 0 .. M.Mask loop
            if M.Cells (J).Hash /= 0 then
               Top_Add (T10, Cs_Str.Aux, (M.Cells (J).Count, M.Cells (J).Len, M.Cells (J).Ikey, M.Cells (J).Ref));
            end if;
         end loop;
      end loop;
      Cs_Top (Tid) := T10;
   end Cs_Agg_Task;

   procedure Cs_Open (Mode : Natural) is
   begin
      Cs_Mode := Mode;
      Cs_Str := Col_Open ("hits", (if Mode = 12 or else Mode = 16 then "SearchPhrase" else "URL"));
      if Mode = 16 then
         Cs_Uid := Col_Open ("hits", "UserID");
      end if;
      if Mode = 36 then
         Cs_Counter := Col_Open ("hits", "CounterID");
         Cs_Date := Col_Open ("hits", "EventDate");
         Cs_Dch := Col_Open ("hits", "DontCountHits");
         Cs_Refresh := Col_Open ("hits", "IsRefresh");
         Cs_Lo := Days_From_Civil (2013, 7, 1);
         Cs_Hi := Days_From_Civil (2013, 7, 31);
      end if;
   end Cs_Open;

   procedure Cs_Run is
      Best : Top10;
   begin
      Counter_Set (Cs_Str.Nblocks);
      Run (Cs_Scatter_Task'Access);
      Counter_Set (NPART);
      Run (Cs_Agg_Task'Access);
      for T in 0 .. NT - 1 loop
         for I in 0 .. Cs_Top (T).N - 1 loop
            Top_Add (Best, Cs_Str.Aux, Cs_Top (T).T (I));
         end loop;
      end loop;
      for I in 0 .. Best.N - 1 loop
         if Cs_Mode = 16 then
            Out_Str (Img (Best.T (I).Ikey) & "|");
         end if;
         Out_Bytes (Cs_Str.Aux, Best.T (I).Ref, I64 (Best.T (I).Len));
         Out_Str ("|" & Img (I64 (Best.T (I).Count)) & ASCII.LF);
      end loop;
   end Cs_Run;

   --  ================================================================================================ C20
   C20_Url : Col;
   C20_Count : array (0 .. MAXT - 1) of Padded;

   procedure C20_Task (Tid : Natural) is
      S : constant Scratch_Ptr := Scr (Tid);
      B, Nbytes : I64;
      Count : I64 := 0;
   begin
      loop
         B := Take;
         exit when B < 0;
         Nbytes := Block_Lengths (C20_Url, B, S.Len);
         Count := Count + Search_Block (C20_Url.Aux, C20_Url.Dir (B).Aux_Off, Nbytes, S.Len, "google", S.Rows);
      end loop;
      C20_Count (Tid) (0) := Count;
   end C20_Task;

   procedure C20_Open is
   begin
      C20_Url := Col_Open ("hits", "URL");
   end C20_Open;

   procedure C20_Run is
      Count : I64 := 0;
   begin
      Counter_Set (C20_Url.Nblocks);
      Run (C20_Task'Access);
      for T in 0 .. NT - 1 loop
         Count := Count + C20_Count (T) (0);
      end loop;
      Out_Str (Img (Count) & ASCII.LF);
   end C20_Run;

   --  ================================================================================================ VK
   --  Les dix plus proches voisins de chaque vecteur de requête, en distance euclidienne au carré, par parcours
   --  exhaustif de la base. Par tranche de VK_TILE vecteurs de base : leurs normes, la tranche transposée (SPEC,
   --  4.9), puis, pour Vk_Front requêtes à la fois, leurs distances aux vecteurs de la tranche (norme de la requête
   --  + norme du vecteur - 2 x produit). Chaque fil garde, par requête, ses dix meilleurs dans un tableau trié par
   --  (distance, identifiant). La transposition, les distances et leur filtre sont du niveau.
   type Near is record
      D : F32;
      Id : I32;
   end record with Convention => C;
   type Near_Vec is array (I64 range 0 .. BIG) of Near;
   type Near_Ptr is access all Near_Vec;
   function To_Near is new Ada.Unchecked_Conversion (Address, Near_Ptr);
   type F32_Vec is array (I64 range 0 .. BIG) of F32;
   type F32_Ptr is access all F32_Vec;
   function To_F32 is new Ada.Unchecked_Conversion (Address, F32_Ptr);
   No_Near : constant Near := (F32'Last, I32'Last);

   Vk_Base, Vk_Query : Col;
   Vk_Nq : I64 := 0;
   Vk_Qn : F32_Ptr;
   Vk_Best : Near_Ptr;  --  dix couples par fil et par requête, puis les dix de la fusion

   function Near_Before (D : F32; Id : I32; X : Near) return Boolean is
     (D < X.D or else (D = X.D and then Id < X.Id)) with Inline;

   --  Insère (D, Id) à sa place parmi les dix couples qui commencent en O.
   procedure Near_Insert (B : Near_Ptr; O : I64; D : F32; Id : I32) is
      J : I64 := VK_K - 1;
   begin
      while J > 0 and then Near_Before (D, Id, B (O + J - 1)) loop
         B (O + J) := B (O + J - 1);
         J := J - 1;
      end loop;
      B (O + J) := (D, Id);
   end Near_Insert;

   --  Adresse d'un vecteur : ils sont lus en place, dans la zone des valeurs.
   function Vk_Vector (C : Col; Row : I64) return Address is
     (C.Data (0)'Address + Storage_Offset (4 * VK_DIM * Row)) with Inline;

   --  Les distances d'une requête aux N vecteurs d'une tranche, dont le premier a l'identifiant Id0, devant ses dix
   --  meilleurs, qui commencent en O. Si toutes dépassent celle du dixième, rien à faire : Vk_Reach rend zéro. Sinon
   --  elles sont présentées dans l'ordre des identifiants, comme si les vecteurs étaient venus un par un : toutes au
   --  niveau portable, celles du masque au niveau spécialisé.
   procedure Vk_Offer (Dist : F32_Ptr; P, N : I64; Id0 : I32; Best : Near_Ptr; O : I64) is
      M : U64 := Level.Vk_Reach (Dist (P)'Address, Best (O + VK_K - 1).D);
      I : I64;
      Id : I32;
   begin
      if M = 0 then
         return;
      end if;
      if Level.Special then
         if N < 64 then
            M := M and (Shift_Left (U64'(1), Natural (N)) - 1);
         end if;
         while M /= 0 loop
            I := I64 (Ctz (M));
            Id := Id0 + I32 (I);
            if Near_Before (Dist (P + I), Id, Best (O + VK_K - 1)) then
               Near_Insert (Best, O, Dist (P + I), Id);
            end if;
            M := M and (M - 1);
         end loop;
      else
         for J in 0 .. N - 1 loop
            Id := Id0 + I32 (J);
            if Near_Before (Dist (P + J), Id, Best (O + VK_K - 1)) then
               Near_Insert (Best, O, Dist (P + J), Id);
            end if;
         end loop;
      end if;
   end Vk_Offer;

   procedure Vk_Task (Tid : Natural) is
      Mine : constant I64 := I64 (Tid) * Vk_Nq * VK_K;
      Front : constant I64 := Level.Vk_Front;
      Norm : constant F32_Ptr := To_F32 (Arena_Alloc (Arenas (Tid), 4 * VK_TILE));
      Tile : constant Address := Arena_Alloc (Arenas (Tid), 4 * VK_DIM * VK_TILE);  --  la tranche transposée : 32 Kio
      Dist : constant F32_Ptr := To_F32 (Arena_Alloc (Arenas (Tid), 4 * VK_TILE * Front));
      Best : constant Near_Ptr := Vk_Best;  --  copies locales : le compilateur ne relit pas ces globales à chaque tour
      Qn : constant F32_Ptr := Vk_Qn;
      Nq : constant I64 := Vk_Nq;
      Bv : constant Address := Vk_Vector (Vk_Base, 0);
      Qv : constant Address := Vk_Vector (Vk_Query, 0);
      M, Row, N, T, Tn, Q : I64;
      V, X : Address;
   begin
      for I in Mine .. Mine + Nq * VK_K - 1 loop
         Best (I) := No_Near;
      end loop;
      loop
         M := Take;
         exit when M < 0;
         Row := M * VEC;
         N := I64'Min (Vk_Base.Nrows - Row, VEC);
         T := 0;
         while T < N loop  --  tranche de vecteurs qui tient dans le cache de premier niveau
            Tn := I64'Min (VK_TILE, N - T);
            V := Bv + Storage_Offset (4 * VK_DIM * (Row + T));
            for I in 0 .. I64'(VK_TILE - 1) loop  --  normes : chaque vecteur avec lui-même ; au-delà de Tn, zéro
               if I < Tn then
                  X := V + Storage_Offset (4 * VK_DIM * I);
                  Norm (I) := Dot (X, X);
               else
                  Norm (I) := 0.0;
               end if;
            end loop;
            Level.Vk_Transpose (V, Tn, Tile);
            Q := 0;
            while Q + Front <= Nq loop
               X := Qv + Storage_Offset (4 * VK_DIM * Q);
               Level.Vk_Many (Tile, X, Norm (0)'Address, Qn (Q)'Address, Dist (0)'Address);
               for Z in 0 .. Front - 1 loop
                  Vk_Offer (Dist, Z * VK_TILE, Tn, I32 (Row + T), Best, Mine + (Q + Z) * VK_K);
               end loop;
               Q := Q + Front;
            end loop;
            while Q < Nq loop
               X := Qv + Storage_Offset (4 * VK_DIM * Q);
               Level.Vk_One (Tile, X, Norm (0)'Address, Qn (Q)'Address, Dist (0)'Address);
               Vk_Offer (Dist, 0, Tn, I32 (Row + T), Best, Mine + Q * VK_K);
               Q := Q + 1;
            end loop;
            T := T + VK_TILE;
         end loop;
      end loop;
   end Vk_Task;

   procedure Vk_Open is
   begin
      Vk_Base := Col_Open ("base", "vec");
      Vk_Query := Col_Open ("query", "vec");
      if Vk_Base.Kind /= 3 or else Vk_Query.Kind /= 3 or else Vk_Base.Aux_Count /= VK_DIM
        or else Vk_Query.Aux_Count /= VK_DIM
      then
         Die ("vecteurs");
      end if;
      Vk_Nq := Vk_Query.Nrows;
      Vk_Qn := To_F32 (Huge_Alloc (4 * Vk_Nq));
      Vk_Best := To_Near (Huge_Alloc (8 * VK_K * (I64 (NT) * Vk_Nq + 1)));
   end Vk_Open;

   procedure Vk_Run is
      Top : constant I64 := I64 (NT) * Vk_Nq * VK_K;  --  les dix de la fusion, après ceux des fils
      X : Address;
      C : Near;
   begin
      for Q in 0 .. Vk_Nq - 1 loop
         X := Vk_Vector (Vk_Query, Q);
         Vk_Qn (Q) := Dot (X, X);
      end loop;
      Counter_Set ((Vk_Base.Nrows + VEC - 1) / VEC);
      Run (Vk_Task'Access);
      for Q in 0 .. Vk_Nq - 1 loop  --  fusion des dix meilleurs de chaque fil
         for J in Top .. Top + VK_K - 1 loop
            Vk_Best (J) := No_Near;
         end loop;
         for T in 0 .. I64 (NT) - 1 loop
            for J in 0 .. I64'(VK_K - 1) loop
               C := Vk_Best ((T * Vk_Nq + Q) * VK_K + J);
               if Near_Before (C.D, C.Id, Vk_Best (Top + VK_K - 1)) then
                  Near_Insert (Vk_Best, Top, C.D, C.Id);
               end if;
            end loop;
         end loop;
         for J in 0 .. I64'(VK_K - 1) loop
            C := Vk_Best (Top + J);
            exit when C.Id = I32'Last;
            Out_Str (Img (Q) & "|" & Img (J + 1) & "|" & Img (I64 (C.Id)) & "|" & Img (I64 (C.D)) & ASCII.LF);
         end loop;
      end loop;
   end Vk_Run;

   --  ================================================================================================ principal
   procedure Nothing_Task (Tid : Natural) is null;

   procedure Main is
      use Ada.Command_Line;
      use Ada.Real_Time;
      type Run_Fn is access procedure;
      Runq : Run_Fn;
      Stdout : constant Ada.Text_IO.Text_Streams.Stream_Access :=
        Ada.Text_IO.Text_Streams.Stream (Ada.Text_IO.Standard_Output);
      Reps : Natural;
      Print : Boolean;
      T0 : Time;
      Us : I64;
   begin
      if Argument_Count < 4 then
         Die ("usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]");
      end if;
      NT := Natural'Value (Argument (2));
      Reps := Natural'Value (Argument (3));
      Data_Dir := To_Unbounded_String (Argument (4));
      Print := Argument_Count > 4 and then Argument (5) = "--print";
      if NT < 1 or else NT > MAXT then
         Die ("nombre de fils");
      end if;
      for Y in Year_Start'Range loop
         Year_Start (Y) := Days_From_Civil (1970 + Y, 1, 1);
      end loop;
      for T in 0 .. NT - 1 loop
         Scr (T) := To_Scratch (Huge_Alloc (Scratch'Size / 8));
      end loop;
      declare
         Q : constant String := Argument (1);
      begin
         if Q = "t1" then
            T1_Open;
            Runq := T1_Run'Access;
         elsif Q = "t6" then
            T6_Open;
            Runq := T6_Run'Access;
         elsif Q = "t9" then
            T9_Open;
            Runq := T9_Run'Access;
         elsif Q = "t18" then
            T18_Open;
            Runq := T18_Run'Access;
         elsif Q = "ts" then
            TS_Open;
            Runq := TS_Run'Access;
         elsif Q = "c4" then
            C4_Open;
            Runq := C4_Run'Access;
         elsif Q = "c12" or else Q = "c16" or else Q = "c33" or else Q = "c36" then
            Cs_Open (Natural'Value (Q (Q'First + 1 .. Q'Last)));
            Runq := Cs_Run'Access;
         elsif Q = "c20" then
            C20_Open;
            Runq := C20_Run'Access;
         elsif Q = "vk" then
            Vk_Open;
            Runq := Vk_Run'Access;
         else
            Die ("requête inconnue");
         end if;
         declare
            Workers : array (1 .. NT - 1) of Worker_Ptr;
         begin
            for I in Workers'Range loop
               Workers (I) := new Worker (I);
            end loop;
            Run (Nothing_Task'Access);
            for R in 0 .. Reps - 1 loop
               for T in 0 .. NT - 1 loop
                  Arena_Reset (Arenas (T));
               end loop;
               Res := Null_Unbounded_String;
               T0 := Clock;
               Runq.all;
               Us := I64 (Long_Float (To_Duration (Clock - T0)) * 1.0E6);
               declare
                  Text : constant String := To_String (Res);
                  Frac : constant String := Img (1_000_000 + Us mod 1_000_000);
               begin
                  String'Write
                    (Stdout,
                     "RESULT;" & Q & ";" & Level.Name & ";" & Img (I64 (NT)) & ";" & Img (I64 (R)) & ";"
                     & Img (Us / 1_000_000) & "." & Frac (Frac'First + 1 .. Frac'Last) & ";" & Hex16 (Fnv1a (Text))
                     & ASCII.LF);
                  if Print and then R = Reps - 1 then
                     String'Write (Stdout, Text);
                  end if;
               end;
               Ada.Text_IO.Flush (Ada.Text_IO.Standard_Output);
            end loop;
            if NT > 1 then
               Pool.Post (null, NT - 1);  --  fin des tâches
            end if;
         end;
      end;
   end Main;

end Engine;
