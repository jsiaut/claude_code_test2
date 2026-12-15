--  v7 : niveau spécialisé des primitives du banc OLAP en Ada (olap/SPEC.md, 7), sous-unité compilée à la place de
--  engine-level_p.adb. Même plan, mêmes structures, mêmes fonctions de hachage ; AVX-512 (F, BW, DQ, VL, VBMI).
--
--    0. décodage : seize valeurs à la fois, par permutation d'octets et décalages variables ; aux positions
--       retenues, huit valeurs à la fois, leurs mots lus par rassemblement (la référence laisse cette boucle à
--       son compilateur, qui la vectorise ainsi ; GNAT ne le fait pas) ;
--    1. sélection : comparaison de 16 valeurs et compression des positions retenues (vpcompressd) ;
--    2. agrégation de T1 : sommes masquées par groupe, huit lignes à la fois ;
--    3. recherche de sous-chaîne : premier et dernier octet de l'aiguille comparés à 64 positions à la fois ;
--    4. répartition : un tampon de 64 octets par partition, vidé par une écriture non temporelle ;
--    5. préchargement des cases et des octets à venir dans les agrégations et les sondes (dans engine.adb, sous
--       Special) ;
--    6. VK : la tranche transposée par registres, quatre requêtes de front, le masque d'une comparaison ; pour
--       les normes, le produit scalaire à seize voies dans un registre, multiplication et addition fusionnées ;
--    7. somme préfixe des blocs en deltas : seize valeurs à la fois, par décalages de voies.
--
--  Le langage n'a pas de type vectoriel. GNAT en fait un d'un tableau (attribut vector_type), et laisse importer
--  les fonctions intégrées de GCC une à une (convention Intrinsic), avec le profil que GCC leur donne : ce sont les
--  formes masquées qu'emploient ses propres en-têtes. Les opérateurs définis ici les habillent.
separate (Engine)
package body Level is

   function Name return Character is ('s');
   function Special return Boolean is (True);

   subtype U16 is Unsigned_16;
   subtype I8 is Integer_8;
   function As_I8 is new Ada.Unchecked_Conversion (U8, I8);
   type B64 is array (0 .. 63) of I8 with Alignment => 64;   --  64 octets (signés : le profil des fonctions de GCC)
   type V16 is array (0 .. 15) of I32 with Alignment => 64;  --  16 entiers de 32 bits
   type L8 is array (0 .. 7) of I64 with Alignment => 64;    --  8 entiers de 64 bits
   type Y8 is array (0 .. 7) of I32 with Alignment => 32;    --  8 entiers de 32 bits (256 bits)
   pragma Machine_Attribute (B64, "vector_type");
   pragma Machine_Attribute (B64, "may_alias");
   pragma Machine_Attribute (V16, "vector_type");
   pragma Machine_Attribute (V16, "may_alias");
   pragma Machine_Attribute (L8, "vector_type");
   pragma Machine_Attribute (L8, "may_alias");
   pragma Machine_Attribute (Y8, "vector_type");
   pragma Machine_Attribute (Y8, "may_alias");
   type F16 is array (0 .. 15) of F32 with Alignment => 64;  --  16 flottants de 32 bits
   pragma Machine_Attribute (F16, "vector_type");
   pragma Machine_Attribute (F16, "may_alias");
   type F8 is array (0 .. 7) of F32 with Alignment => 32;    --  8 flottants (256 bits)
   pragma Machine_Attribute (F8, "vector_type");
   type F4 is array (0 .. 3) of F32 with Alignment => 16;    --  4 flottants (128 bits)
   pragma Machine_Attribute (F4, "vector_type");
   type D8 is array (0 .. 7) of Long_Float with Alignment => 64;  --  8 flottants de 64 bits : deux voies de F16 chacun
   pragma Machine_Attribute (D8, "vector_type");
   function To_D8 is new Ada.Unchecked_Conversion (F16, D8);
   function To_F16 is new Ada.Unchecked_Conversion (D8, F16);
   function To_V16 is new Ada.Unchecked_Conversion (B64, V16);
   function To_L8 is new Ada.Unchecked_Conversion (B64, L8);

   --  Fonctions intégrées de GCC. Formes masquées : (opérandes, valeur des voies hors masque, masque).
   function Load8 (P : Address; W : B64; M : U64) return B64
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_loaddquqi512_mask";
   function Load32 (P : Address; W : V16; M : U16) return V16
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_loaddqusi512_mask";
   function Load32 (P : Address; W : Y8; M : U8) return Y8
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_loaddqusi256_mask";
   function Load64 (P : Address; W : L8; M : U8) return L8
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_loaddqudi512_mask";
   procedure Store32 (P : Address; A : V16; M : U16)
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_storedqusi512_mask";
   procedure Store32 (P : Address; A : Y8; M : U8)
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_storedqusi256_mask";
   procedure Compress_Store (P : Address; A : V16; M : U16)
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_compressstoresi512_mask";
   procedure Stream_Store (P : Address; A : L8)
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_movntdq512";
   procedure Sfence with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_sfence";
   procedure Builtin_Prefetch (A : Address; Write, Locality : Integer)
     with Import, Convention => Intrinsic, External_Name => "__builtin_prefetch";
   function Popcount (X : U32) return Integer
     with Import, Convention => Intrinsic, External_Name => "__builtin_popcount";
   function Permute8 (X, Idx, W : B64; M : U64) return B64
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_permvarqi512_mask";
   function Srlv32 (X, Count, W : V16; M : U16) return V16
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_psrlv16si_mask";
   function Srlv64 (X, Count, W : L8; M : U8) return L8
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_psrlv8di_mask";
   function Sllv64 (X, Count, W : L8; M : U8) return L8
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_psllv8di_mask";
   function And32 (A, B, W : V16; M : U16) return V16
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_pandd512_mask";
   function And64 (A, B, W : L8; M : U8) return L8
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_pandq512_mask";
   function Or64 (A, B, W : L8; M : U8) return L8
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_porq512_mask";
   function Add32 (A, B, W : V16; M : U16) return V16
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_paddd512_mask";
   function Add32 (A, B, W : Y8; M : U8) return Y8
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_paddd256_mask";
   function Add64 (A, B, W : L8; M : U8) return L8
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_paddq512_mask";
   function Sub64 (A, B, W : L8; M : U8) return L8
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_psubq512_mask";
   function Mul64 (A, B, W : L8; M : U8) return L8
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_pmullq512_mask";
   function Widen (X : Y8; W : L8; M : U8) return L8
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_pmovsxdq512_mask";
   function Narrow (X : L8; W : Y8; M : U8) return Y8
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_pmovqd512_mask";
   function Cmp8 (A, B : B64; Op : Integer; M : U64) return U64
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_cmpb512_mask";
   function Cmp32 (A, B : V16; Op : Integer; M : U16) return U16
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_cmpd512_mask";
   function Cmp32 (A, B : Y8; Op : Integer; M : U8) return U8
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_cmpd256_mask";
   function Gather64 (W : L8; Base : Address; Idx : L8; M : I8; Scale : Integer) return L8  --  masque signé, ici
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_gatherdiv8di";
   function Fill8 (X : I8; W : B64; M : U64) return B64
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_pbroadcastb512_gpr_mask";
   function Fill32 (X : I32; W : V16; M : U16) return V16
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_pbroadcastd512_gpr_mask";
   function Fill32 (X : I32; W : Y8; M : U8) return Y8
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_pbroadcastd256_gpr_mask";
   function Fill64 (X : I64; W : L8; M : U8) return L8
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_pbroadcastq512_gpr_mask";
   function Align32 (A, B : V16; Count : Integer; W : V16; M : U16) return V16  --  voies de (A, B) décalées de Count
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_alignd512_mask";
   function Permute32 (X, Idx, W : V16; M : U16) return V16
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_permvarsi512_mask";
   function Fmadd (A, B, C : F16; M : Integer_16; Rounding : Integer) return F16  --  A x B + C ; masque signé, ici
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_vfmaddps512_mask";
   function Half (X : F16; Which : Integer; W : F8; M : U8) return F8  --  moitié basse (0) ou haute (1)
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_extractf32x8_mask";
   function Half (X : F8; Which : Integer) return F4
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_vextractf128_ps256";
   function Addf (A, B : F8) return F8
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_addps256";
   function Addf (A, B : F4) return F4
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_addps";
   function Addf (A, B, W : F16; M : Integer_16; Rounding : Integer) return F16  --  masque signé, ici aussi
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_addps512_mask";
   function Cmpf (A, B : F16; Op : Integer; M : U16; Rounding : Integer) return U16
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_cmpps512_mask";
   function Pairs_Low (A, B, W : F16; M : U16) return F16  --  voies entrelacées, par quart de registre : les basses
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_unpcklps512_mask";
   function Pairs_High (A, B, W : F16; M : U16) return F16  --  les hautes
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_unpckhps512_mask";
   function Pairs_Low (A, B, W : D8; M : U8) return D8
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_unpcklpd512_mask";
   function Pairs_High (A, B, W : D8; M : U8) return D8
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_unpckhpd512_mask";
   function Quarters (A, B : F16; Which : Integer; W : F16; M : U16) return F16  --  deux quarts de A, deux de B
     with Import, Convention => Intrinsic, External_Name => "__builtin_ia32_shuf_f32x4_mask";
   EQ : constant := 0;  --  opérations de comparaison
   LE : constant := 2;
   GE : constant := 5;

   Zero8 : constant B64 := [others => 0];
   Zero32 : constant V16 := [others => 0];
   Zero32y : constant Y8 := [others => 0];
   Zero64 : constant L8 := [others => 0];

   Iota : constant V16 := [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15];

   --  Une même valeur dans toutes les voies. Par la fonction intégrée : écrit en agrégat, un vecteur de 512 bits est
   --  bâti en deux moitiés sur la pile, puis relu d'un trait.
   function Fill (X : U8) return B64 is (Fill8 (As_I8 (X), Zero8, U64'Last)) with Inline;
   function Fill (X : I32) return V16 is (Fill32 (X, Zero32, 16#FFFF#)) with Inline;
   function Fill (X : I32) return Y8 is (Fill32 (X, Zero32y, 16#FF#)) with Inline;
   function Fill (X : I64) return L8 is (Fill64 (X, Zero64, 16#FF#)) with Inline;
   function "+" (A, B : V16) return V16 is (Add32 (A, B, A, 16#FFFF#)) with Inline;
   function "+" (A, B : Y8) return Y8 is (Add32 (A, B, A, 16#FF#)) with Inline;
   function "-" (A, B : L8) return L8 is (Sub64 (A, B, A, 16#FF#)) with Inline;
   function "*" (A, B : L8) return L8 is (Mul64 (A, B, A, 16#FF#)) with Inline;
   function "and" (A, B : V16) return V16 is (And32 (A, B, A, 16#FFFF#)) with Inline;
   function "and" (A, B : L8) return L8 is (And64 (A, B, A, 16#FF#)) with Inline;
   function "or" (A, B : L8) return L8 is (Or64 (A, B, A, 16#FF#)) with Inline;
   function Shr (X, Count : V16) return V16 is (Srlv32 (X, Count, X, 16#FFFF#)) with Inline;  --  voie par voie
   function Shr (X, Count : L8) return L8 is (Srlv64 (X, Count, X, 16#FF#)) with Inline;
   function Shl (X, Count : L8) return L8 is (Sllv64 (X, Count, X, 16#FF#)) with Inline;
   function Widen (X : Y8) return L8 is (Widen (X, Zero64, 16#FF#)) with Inline;    --  32 bits étendus à 64, signés
   function Narrow (X : L8) return Y8 is (Narrow (X, Zero32y, 16#FF#)) with Inline;
   function Load (P : Address) return V16 is (Load32 (P, Zero32, 16#FFFF#)) with Inline;
   function Load (P : Address) return Y8 is (Load32 (P, Zero32y, 16#FF#)) with Inline;
   function Load (P : Address) return L8 is (Load64 (P, Zero64, 16#FF#)) with Inline;
   function Load (P : Address) return B64 is (Load8 (P, Zero8, U64'Last)) with Inline;
   --  Voies qui portent encore une ligne, quand il en reste Left.
   function Live16 (Left : I64) return U16 is
     (if Left >= 16 then 16#FFFF# else Shift_Left (U16'(1), Natural (Left)) - 1) with Inline;
   function Live8 (Left : I64) return U8 is
     (if Left >= 8 then 16#FF# else Shift_Left (U8'(1), Natural (Left)) - 1) with Inline;

   procedure Prefetch (A : Address) is
   begin
      Builtin_Prefetch (A, 0, 3);
   end Prefetch;

   ------------------------------------------------------------------------------------------------ 0. décodage
   --  Seize valeurs à la fois (largeur de 25 bits au plus) : elles occupent 2 x largeur octets ; une permutation
   --  d'octets (vpermb) amène dans chaque voie de 32 bits les 4 octets où commence sa valeur, un décalage variable
   --  la cale, un masque la borne. Au-delà de 25 bits : huit valeurs à la fois dans des voies de 64 bits.
   type Unpack_Entry is record
      Idx : B64;
      Sh32 : V16;
      Sh64 : L8;
   end record;
   Unpack_Tab : array (1 .. 32) of Unpack_Entry;

   procedure Unpack_Tables is
   begin
      for W in 1 .. 32 loop
         if W <= 25 then
            for J in 0 .. 15 loop
               for K in 0 .. 3 loop
                  Unpack_Tab (W).Idx (4 * J + K) := I8 (J * W / 8 + K);
               end loop;
               Unpack_Tab (W).Sh32 (J) := I32 (J * W mod 8);
            end loop;
         else
            for J in 0 .. 7 loop
               for K in 0 .. 7 loop
                  Unpack_Tab (W).Idx (8 * J + K) := I8 (J * W / 8 + K);
               end loop;
               Unpack_Tab (W).Sh64 (J) := I64 (J * W mod 8);
            end loop;
         end if;
      end loop;
   end Unpack_Tables;

   --  Décode N valeurs de W bits, compactées à partir du mot Off de la zone des valeurs, et leur ajoute Min ; écrit
   --  des groupes entiers de 16.
   procedure Unpack_Bits (C : Col; Off : I64; W : Natural; N : I64; Base : U32; Outp : in out I32_Vec) is
      Vbase : constant V16 := Fill (As_I32 (Base));
      I : I64 := 0;
   begin
      if W = 0 then
         while I < N loop
            Store32 (Outp (Outp'First + I)'Address, Vbase, 16#FFFF#);
            I := I + 16;
         end loop;
         return;
      end if;
      declare
         T : Unpack_Entry renames Unpack_Tab (W);
         P : Address := C.Data (Off)'Address;
      begin
         if W <= 25 then
            declare
               Mask : constant V16 := Fill (I32 (2 ** W - 1));
               --  octets lus : pas au-delà de ce que le format garantit
               Need : constant U64 := Shift_Left (U64'(1), 2 * W + 4) - 1;
            begin
               while I < N loop
                  Store32 (Outp (Outp'First + I)'Address,
                           (Shr (To_V16 (Permute8 (Load8 (P, Zero8, Need), T.Idx, Zero8, U64'Last)), T.Sh32) and Mask)
                           + Vbase, 16#FFFF#);
                  P := P + Storage_Offset (2 * W);
                  I := I + 16;
               end loop;
            end;
         else
            declare
               Mask : constant L8 := Fill (I64 (2) ** W - 1);
               Base8 : constant Y8 := Fill (As_I32 (Base));
               Need : constant U64 := Shift_Left (U64'(1), W + 8) - 1;
            begin
               while I < N loop
                  Store32 (Outp (Outp'First + I)'Address,
                           Narrow (Shr (To_L8 (Permute8 (Load8 (P, Zero8, Need), T.Idx, Zero8, U64'Last)), T.Sh64)
                                   and Mask) + Base8, 16#FF#);
                  P := P + Storage_Offset (W);
                  I := I + 8;
               end loop;
            end;
         end if;
      end;
   end Unpack_Bits;

   --  Les mêmes valeurs aux positions Pos (rangs à partir du mot Off), dans l'ordre. Huit positions à la fois : les
   --  deux mots où tient chaque valeur sont lus par rassemblement, dans les seules voies qui portent une ligne.
   procedure Sel_Bits (C : Col; Off : I64; W : Natural; Base : U32; Pos : I32_Vec; N : I64; Outp : in out I32_Vec) is
      Vbase : constant Y8 := Fill (As_I32 (Base));
      I : I64 := 0;
   begin
      if W = 0 then
         while I < N loop
            Store32 (Outp (Outp'First + I)'Address, Vbase, Live8 (N - I));
            I := I + 8;
         end loop;
         return;
      end if;
      declare
         Words : constant Address := C.Data (Off)'Address;
         Vw : constant L8 := Fill (I64 (W));
         Mask : constant L8 := Fill (I64 (2) ** W - 1);
         C1 : constant L8 := Fill (1);
         C6 : constant L8 := Fill (6);
         C63 : constant L8 := Fill (63);
         Live : U8;
         Bit, Idx, Sh, V : L8;
      begin
         while I < N loop
            Live := Live8 (N - I);
            Bit := Widen (Load32 (Pos (Pos'First + I)'Address, Zero32y, Live)) * Vw;
            Idx := Shr (Bit, C6);
            Sh := Bit and C63;
            V := Shr (Gather64 (Zero64, Words, Idx, As_I8 (Live), 8), Sh)
              or Shl (Shl (Gather64 (Zero64, Words + 8, Idx, As_I8 (Live), 8), C1), C63 - Sh);
            Store32 (Outp (Outp'First + I)'Address, Narrow (V and Mask) + Vbase, Live);
            I := I + 8;
         end loop;
      end;
   end Sel_Bits;

   ------------------------------------------------------------------------------------------------ 7. somme préfixe
   --  Seize valeurs à la fois : quatre additions du registre décalé de 1, 2, 4 puis 8 voies, plus la dernière valeur
   --  du registre d'avant. Écrit des groupes entiers de 16.
   procedure Prefix_Sum (Outp : in out I32_Vec; N : I64; First : I32) is
      Last : constant V16 := Fill (I32'(15));
      Carry : V16 := Zero32;
      X : V16;
      I : I64 := 0;
   begin
      Outp (Outp'First) := First;
      while I < N loop
         X := Load (Outp (Outp'First + I)'Address);
         X := X + Align32 (X, Zero32, 15, Zero32, 16#FFFF#);
         X := X + Align32 (X, Zero32, 14, Zero32, 16#FFFF#);
         X := X + Align32 (X, Zero32, 12, Zero32, 16#FFFF#);
         X := X + Align32 (X, Zero32, 8, Zero32, 16#FFFF#);
         X := X + Carry;
         Store32 (Outp (Outp'First + I)'Address, X, 16#FFFF#);
         Carry := Permute32 (X, Last, Zero32, 16#FFFF#);
         I := I + 16;
      end loop;
   end Prefix_Sum;

   ------------------------------------------------------------------------------------------------ 6. VK
   --  Produit scalaire, pour les normes : seize voies dans un registre, multiplication et addition fusionnées ; puis
   --  réduction par moitiés : 512 bits, 256, 128, et les quatre dernières voies lues comme un tableau.
   Zerof : constant F16 := [others => 0.0];
   Zerof8 : constant F8 := [others => 0.0];
   Zerod : constant D8 := [others => 0.0];
   Minus_Two : constant F16 := [others => -2.0];

   type Vk_Vec is array (0 .. VK_DIM / 16 - 1) of F16;  --  un vecteur de VK : huit registres, alignés sur 64 octets
   type Vk_Ptr is access all Vk_Vec;
   function To_Vk is new Ada.Unchecked_Conversion (Address, Vk_Ptr);

   function Dot (A, B : Address) return F32 is
      X : constant Vk_Ptr := To_Vk (A);
      Y : constant Vk_Ptr := To_Vk (B);
      S : F16 := Zerof;
      S8 : F8;
      S4 : F4;
   begin
      for K in Vk_Vec'Range loop
         S := Fmadd (X (K), Y (K), S, -1, 4);
      end loop;
      S8 := Addf (Half (S, 0, Zerof8, 16#FF#), Half (S, 1, Zerof8, 16#FF#));
      S4 := Addf (Half (S8, 0), Half (S8, 1));
      return (S4 (0) + S4 (2)) + (S4 (1) + S4 (3));
   end Dot;

   --  Tranche transposée (SPEC, 4.9) : T porte les 64 vecteurs d'une tranche composante par composante, quatre
   --  registres par rangée. Seize vecteurs sur seize composantes se transposent dans les registres : voies
   --  entrelacées par paires, puis par quatre, puis quarts de registre échangés.
   type Reg16 is array (0 .. 15) of F16;
   type Registers is array (0 .. VK_DIM * VK_TILE / 16 - 1) of F16;  --  la tranche, ou ses vecteurs, par registres
   type Scalars is array (0 .. VK_DIM * VK_TILE - 1) of F32;          --  les mêmes, composante par composante
   EVEN : constant := 16#88#;  --  quarts 0 et 2 de chaque opérande ; ODD : quarts 1 et 3
   ODD : constant := 16#DD#;
   LE_OQ : constant := 18;     --  comparaison de flottants : inférieur ou égal

   --  Un flottant diffusé dans les seize voies, par la diffusion des entiers : X porte ses bits (un agrégat
   --  [others => X] est bâti voie par voie, en seize insertions). Les requêtes et leurs normes sont lues ainsi,
   --  comme des entiers : la diffusion part alors de la mémoire, sans passer par un registre.
   function Bits is new Ada.Unchecked_Conversion (F32, I32);
   function To_F16 is new Ada.Unchecked_Conversion (V16, F16);
   function Fill (X : I32) return F16 is (To_F16 (Fill32 (X, Zero32, 16#FFFF#))) with Inline;
   function Fours_Low (A, B : F16) return F16 is (To_F16 (Pairs_Low (To_D8 (A), To_D8 (B), Zerod, 16#FF#)));
   function Fours_High (A, B : F16) return F16 is (To_F16 (Pairs_High (To_D8 (A), To_D8 (B), Zerod, 16#FF#)));
   pragma Inline (Fours_Low, Fours_High);

   procedure Transpose16 (R : in out Reg16) is
      T, U : Reg16;
      Ab_Lo, Ab_Hi, Cd_Lo, Cd_Hi : F16;
   begin
      for I in 0 .. 7 loop
         T (2 * I) := Pairs_Low (R (2 * I), R (2 * I + 1), Zerof, 16#FFFF#);
         T (2 * I + 1) := Pairs_High (R (2 * I), R (2 * I + 1), Zerof, 16#FFFF#);
      end loop;
      for G in 0 .. 3 loop
         U (4 * G) := Fours_Low (T (4 * G), T (4 * G + 2));
         U (4 * G + 1) := Fours_High (T (4 * G), T (4 * G + 2));
         U (4 * G + 2) := Fours_Low (T (4 * G + 1), T (4 * G + 3));
         U (4 * G + 3) := Fours_High (T (4 * G + 1), T (4 * G + 3));
      end loop;
      for E in 0 .. 3 loop
         Ab_Lo := Quarters (U (E), U (4 + E), EVEN, Zerof, 16#FFFF#);
         Ab_Hi := Quarters (U (E), U (4 + E), ODD, Zerof, 16#FFFF#);
         Cd_Lo := Quarters (U (8 + E), U (12 + E), EVEN, Zerof, 16#FFFF#);
         Cd_Hi := Quarters (U (8 + E), U (12 + E), ODD, Zerof, 16#FFFF#);
         R (E) := Quarters (Ab_Lo, Cd_Lo, EVEN, Zerof, 16#FFFF#);
         R (4 + E) := Quarters (Ab_Hi, Cd_Hi, EVEN, Zerof, 16#FFFF#);
         R (8 + E) := Quarters (Ab_Lo, Cd_Lo, ODD, Zerof, 16#FFFF#);
         R (12 + E) := Quarters (Ab_Hi, Cd_Hi, ODD, Zerof, 16#FFFF#);
      end loop;
   end Transpose16;
   pragma Inline (Transpose16);

   procedure Vk_Transpose (V : Address; N : I64; T : Address) is
   begin
      if N < VK_TILE then  --  tranche incomplète, la dernière d'une table : copie, complétée par des zéros
         declare
            Src : Scalars with Import, Address => V;
            Dst : Scalars with Import, Address => T;
         begin
            for K in 0 .. VK_DIM - 1 loop
               for J in 0 .. VK_TILE - 1 loop
                  Dst (K * VK_TILE + J) := (if I64 (J) < N then Src (J * VK_DIM + K) else 0.0);
               end loop;
            end loop;
         end;
         return;
      end if;
      declare
         Src : Registers with Import, Address => V;  --  vecteur J, registre C : 8 * J + C
         Dst : Registers with Import, Address => T;  --  rangée K, registre I : 4 * K + I
         R : Reg16;
      begin
         for Jb in 0 .. VK_TILE / 16 - 1 loop
            for Kb in 0 .. VK_DIM / 16 - 1 loop
               for I in Reg16'Range loop
                  R (I) := Src (8 * (16 * Jb + I) + Kb);
               end loop;
               Transpose16 (R);
               for D in Reg16'Range loop
                  Dst (4 * (16 * Kb + D) + Jb) := R (D);
               end loop;
            end loop;
         end loop;
      end;
   end Vk_Transpose;

   function Vk_Front return I64 is (4);

   --  Distances d'une requête, puis de quatre menées de front, aux 64 vecteurs de la tranche. Chaque composante d'une
   --  requête, diffusée dans un registre, multiplie une rangée de T ; quatre registres d'accumulateurs par requête
   --  sont ses 64 produits scalaires, sans réduction. À quatre requêtes, chaque rangée, lue une fois, sert les quatre.
   type Row16 is array (0 .. VK_TILE / 16 - 1) of F16;
   type Vk_Bits is array (0 .. VK_DIM - 1) of I32;         --  une requête, puis quatre, et leurs normes : les bits
   type Four_Queries is array (0 .. 4 * VK_DIM - 1) of I32;  --  de leurs flottants
   type Four_Norms is array (0 .. 3) of I32;

   procedure Vk_One (T, Q, Norm, Qn, Dist : Address) is
      Tl : Registers with Import, Address => T;
      Qs : Vk_Bits with Import, Address => Q;
      Nm : Row16 with Import, Address => Norm;
      Xn : I32 with Import, Address => Qn;
      D : Row16 with Import, Address => Dist;
      S : Row16 := [others => Zerof];
      X : F16;
   begin
      for K in 0 .. VK_DIM - 1 loop
         X := Fill (Qs (K));
         for I in Row16'Range loop
            S (I) := Fmadd (X, Tl (4 * K + I), S (I), -1, 4);
         end loop;
      end loop;
      X := Fill (Xn);
      for I in Row16'Range loop
         D (I) := Fmadd (Minus_Two, S (I), Addf (X, Nm (I), Zerof, -1, 4), -1, 4);
      end loop;
   end Vk_One;

   procedure Vk_Many (T, Q, Norm, Qn, Dist : Address) is
      Tl : Registers with Import, Address => T;
      Qs : Four_Queries with Import, Address => Q;
      Nm : Row16 with Import, Address => Norm;
      Xn : Four_Norms with Import, Address => Qn;
      D : Reg16 with Import, Address => Dist;  --  quatre requêtes, quatre registres chacune
      S : Reg16 := [others => Zerof];
      T0, T1, T2, T3, X : F16;
   begin
      for K in 0 .. VK_DIM - 1 loop
         T0 := Tl (4 * K);
         T1 := Tl (4 * K + 1);
         T2 := Tl (4 * K + 2);
         T3 := Tl (4 * K + 3);
         for Z in 0 .. 3 loop
            X := Fill (Qs (Z * VK_DIM + K));
            S (4 * Z) := Fmadd (X, T0, S (4 * Z), -1, 4);
            S (4 * Z + 1) := Fmadd (X, T1, S (4 * Z + 1), -1, 4);
            S (4 * Z + 2) := Fmadd (X, T2, S (4 * Z + 2), -1, 4);
            S (4 * Z + 3) := Fmadd (X, T3, S (4 * Z + 3), -1, 4);
         end loop;
      end loop;
      for Z in 0 .. 3 loop
         X := Fill (Xn (Z));
         for I in Row16'Range loop
            D (4 * Z + I) := Fmadd (Minus_Two, S (4 * Z + I), Addf (X, Nm (I), Zerof, -1, 4), -1, 4);
         end loop;
      end loop;
   end Vk_Many;

   --  Masque des distances de la tranche qui ne dépassent pas W : un bit par vecteur.
   function Vk_Reach (Dist : Address; W : F32) return U64 is
      D : Row16 with Import, Address => Dist;
      X : constant F16 := Fill (Bits (W));
      M : U64 := 0;
   begin
      for I in Row16'Range loop
         M := M or Shift_Left (U64 (Cmpf (D (I), X, LE_OQ, 16#FFFF#, 4)), 16 * I);
      end loop;
      return M;
   end Vk_Reach;

   ------------------------------------------------------------------------------------------------ 1. sélection
   --  Masque des valeurs de V (I ..) comprises entre Lo et Hi, parmi celles qui restent.
   function Between (P : Address; Lo, Hi : V16; Left : I64) return U16 is
      X : constant V16 := Load (P);
   begin
      return Cmp32 (X, Lo, GE, Live16 (Left)) and Cmp32 (X, Hi, LE, 16#FFFF#);
   end Between;
   pragma Inline (Between);

   function Sel_Between (V : I32_Vec; N : I64; Lo, Hi : I32; Base : I64; Pos : in out I32_Vec) return I64 is
      Vlo : constant V16 := Fill (Lo);
      Vhi : constant V16 := Fill (Hi);
      Step : constant V16 := Fill (16);
      Idx : V16 := Fill (I32 (Base)) + Iota;
      K : I64 := 0;
      I : I64 := 0;
      M : U16;
   begin
      while I < N loop
         M := Between (V (V'First + I)'Address, Vlo, Vhi, N - I);
         Compress_Store (Pos (Pos'First + K)'Address, Idx, M);
         K := K + I64 (Popcount (U32 (M)));
         Idx := Idx + Step;
         I := I + 16;
      end loop;
      return K;
   end Sel_Between;

   function Keep_Between
     (V, Pos_In, Pay_In : I32_Vec; N : I64; Lo, Hi : I32; Pos_Out, Pay_Out : in out I32_Vec) return I64
   is
      Vlo : constant V16 := Fill (Lo);
      Vhi : constant V16 := Fill (Hi);
      K : I64 := 0;
      I : I64 := 0;
      M : U16;
   begin
      while I < N loop
         M := Between (V (V'First + I)'Address, Vlo, Vhi, N - I);
         Compress_Store (Pos_Out (Pos_Out'First + K)'Address, Load (Pos_In (Pos_In'First + I)'Address), M);
         Compress_Store (Pay_Out (Pay_Out'First + K)'Address, Load (Pay_In (Pay_In'First + I)'Address), M);
         K := K + I64 (Popcount (U32 (M)));
         I := I + 16;
      end loop;
      return K;
   end Keep_Between;

   ------------------------------------------------------------------------------------------------ 2. agrégation de T1
   --  Huit lignes à la fois : pour chacun des six groupes, un masque et cinq additions masquées. Les accumulateurs
   --  d'un groupe sont un enregistrement, et les six groupes six variables : dans un tableau, le compilateur les
   --  gardait aussi en mémoire, récrits à chaque tour.
   procedure T1_Aggregate
     (Agg : in out Agg1_Array; Grp, Qty, Ext, Disc : I32_Vec; Dp, Ch : I64_Vec; Has_Ship : Boolean;
      Ship : I32_Vec; Cut : I32; N : I64; Sel : in out I32_Vec)
   is
      pragma Unreferenced (Sel);
      type Sums is record
         Qty, Base, Disc_Price, Charge, Disc : L8 := Zero64;
         Count : I64 := 0;
      end record;
      S0, S1, S2, S3, S4, S5 : Sums;
      Vcut : constant Y8 := Fill (Cut);
      I : I64 := 0;
      Live : U8;
      G8 : Y8;
      Q, E, D, X, Y : L8;

      procedure Add (S : in out Sums; G : I32) with Inline_Always is
         M : constant U8 := Cmp32 (G8, Fill (G), EQ, Live);
      begin
         S.Qty := Add64 (S.Qty, Q, S.Qty, M);
         S.Base := Add64 (S.Base, E, S.Base, M);
         S.Disc_Price := Add64 (S.Disc_Price, X, S.Disc_Price, M);
         S.Charge := Add64 (S.Charge, Y, S.Charge, M);
         S.Disc := Add64 (S.Disc, D, S.Disc, M);
         S.Count := S.Count + I64 (Popcount (U32 (M)));
      end Add;

      function Sum (V : L8) return I64 is (V (0) + V (1) + V (2) + V (3) + V (4) + V (5) + V (6) + V (7)) with Inline;
      procedure Flush (A : in out Agg1; S : Sums) with Inline_Always is
      begin
         A.Qty := A.Qty + Sum (S.Qty);
         A.Base := A.Base + Sum (S.Base);
         A.Disc_Price := A.Disc_Price + Sum (S.Disc_Price);
         A.Charge := A.Charge + Sum (S.Charge);
         A.Disc := A.Disc + Sum (S.Disc);
         A.Count := A.Count + S.Count;
      end Flush;
   begin
      while I < N loop
         Live := Live8 (N - I);
         if Has_Ship then
            Live := Cmp32 (Y8'(Load (Ship (I)'Address)), Vcut, LE, Live);
         end if;
         G8 := Load (Grp (I)'Address);
         Q := Widen (Y8'(Load (Qty (I)'Address)));
         E := Widen (Y8'(Load (Ext (I)'Address)));
         D := Widen (Y8'(Load (Disc (I)'Address)));
         X := Load (Dp (I)'Address);
         Y := Load (Ch (I)'Address);
         Add (S0, 0);
         Add (S1, 1);
         Add (S2, 2);
         Add (S3, 3);
         Add (S4, 4);
         Add (S5, 5);
         I := I + 8;
      end loop;
      Flush (Agg (0), S0);
      Flush (Agg (1), S1);
      Flush (Agg (2), S2);
      Flush (Agg (3), S3);
      Flush (Agg (4), S4);
      Flush (Agg (5), S5);
   end T1_Aggregate;

   ------------------------------------------------------------------------------------------------ 3. sous-chaînes
   --  Candidates parmi les 64 positions qui partent de P : premier octet de l'aiguille en P + i, dernier en
   --  P + i + M - 1.
   function Search_Step return I64 is (64);
   function Search_Candidates (P : Address; M : I64; C0, C1 : U8) return U64 is
     (Cmp8 (Load (P), Fill (C0), EQ, U64'Last) and Cmp8 (Load (P + Storage_Offset (M - 1)), Fill (C1), EQ, U64'Last));

   ------------------------------------------------------------------------------------------------ 4. répartition
   --  Chaque partition a un tampon de 64 octets ; plein, il part d'un trait dans le morceau, sans passer par le
   --  cache. La taille d'un tuple divise 64.
   procedure Parts_Init (P : in out Parts; A : Natural; Tsize : I64) is
   begin
      if P.Wc = Null_Address then
         P.Wc := Huge_Alloc (64 * NPART);
      end if;
      P.Cur := [others => Null_Address];
      P.Lim := [others => Null_Address];
      P.Head := [others => Null_Address];
      P.Tail := [others => Null_Address];
      P.Fill := [others => 0];
      P.Tsize := Tsize;
      P.Arena := A;
   end Parts_Init;

   procedure Parts_Chunk (P : in out Parts; K : Natural) is
      Ch : constant Address := Arena_Alloc (Arenas (P.Arena), 64 + CHUNK);
      C : constant PChunk_Ptr := To_Chunk (Ch);
   begin
      C.Next := Null_Address;
      C.Used := 0;
      if P.Tail (K) /= Null_Address then
         To_Chunk (P.Tail (K)).Used := I32 (P.Cur (K) - (P.Tail (K) + 64));
         To_Chunk (P.Tail (K)).Next := Ch;
      else
         P.Head (K) := Ch;
      end if;
      P.Tail (K) := Ch;
      P.Cur (K) := Ch + 64;
      P.Lim (K) := P.Cur (K) + CHUNK;
   end Parts_Chunk;

   function Parts_Push (P : in out Parts; K : Natural) return Address is
      W : constant Address := P.Wc + Storage_Offset (64 * K);
      F : Storage_Offset := Storage_Offset (P.Fill (K));
   begin
      if F = 64 then  --  tampon plein : il est vidé avant de resservir
         if P.Cur (K) = P.Lim (K) then
            Parts_Chunk (P, K);
         end if;
         Stream_Store (P.Cur (K), Load (W));
         P.Cur (K) := P.Cur (K) + 64;
         F := 0;
      end if;
      P.Fill (K) := U8 (F + Storage_Offset (P.Tsize));
      return W + F;
   end Parts_Push;

   procedure Parts_Close (P : in out Parts) is
   begin
      for K in 0 .. NPART - 1 loop
         if P.Fill (K) /= 0 then
            if P.Cur (K) = P.Lim (K) then
               Parts_Chunk (P, K);
            end if;
            declare
               F : constant Storage_Offset := Storage_Offset (P.Fill (K));
               Src : Storage_Array (1 .. F) with Import, Address => P.Wc + Storage_Offset (64 * K);
               Dst : Storage_Array (1 .. F) with Import, Address => P.Cur (K);
            begin
               Dst := Src;
               P.Cur (K) := P.Cur (K) + F;
               P.Fill (K) := 0;
            end;
         end if;
         if P.Tail (K) /= Null_Address then
            To_Chunk (P.Tail (K)).Used := I32 (P.Cur (K) - (P.Tail (K) + 64));
         end if;
      end loop;
      Sfence;
   end Parts_Close;

begin
   Unpack_Tables;
end Level;
