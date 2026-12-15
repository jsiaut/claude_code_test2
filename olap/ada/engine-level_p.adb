--  v7 : niveau portable des primitives du banc OLAP en Ada (olap/SPEC.md, 7) : aucune vectorisation explicite,
--  aucune construction propre à une famille de processeurs.
separate (Engine)
package body Level is

   function Name return Character is ('p');
   function Special return Boolean is (False);

   ------------------------------------------------------------------------------------------------ décodage
   --  Une routine par largeur, instance d'un générique : un groupe de 64 valeurs occupe W mots, les positions sont
   --  des constantes. Deux formes, comme la référence : quand W divise 64, chaque valeur tient dans un mot ; sinon,
   --  deux mots voisins sont toujours combinés et le groupe est déroulé.
   generic
      W : Natural;
   procedure Unpack_G (Inp : U64_Vec; Outp : in out I32_Vec; N : I64; Base : U32);

   procedure Unpack_G (Inp : U64_Vec; Outp : in out I32_Vec; N : I64; Base : U32) is
      Mask : constant U64 := Shift_Left (U64'(1), W) - 1;
      Stop : constant I64 := Outp'First + N;
      I : I64 := Inp'First;
      G : I64 := Outp'First;
   begin
      while G < Stop loop
         if 64 mod W = 0 then
            for J in 0 .. 63 loop
               Outp (G + I64 (J)) :=
                 As_I32 (U32'Mod (Shift_Right (Inp (I + I64 (J * W / 64)), J * W mod 64) and Mask) + Base);
            end loop;
         else
            for J in 0 .. 63 loop
               pragma Loop_Optimize (Unroll);
               declare
                  Idx : constant I64 := I + I64 (J * W / 64);
                  Sh : constant Natural := J * W mod 64;
                  V : constant U64 :=
                    Shift_Right (Inp (Idx), Sh) or Shift_Left (Shift_Left (Inp (Idx + 1), 1), 63 - Sh);
               begin
                  Outp (G + I64 (J)) := As_I32 (U32'Mod (V and Mask) + Base);
               end;
            end loop;
         end if;
         I := I + I64 (W);
         G := G + 64;
      end loop;
   end Unpack_G;

   procedure Unpack_1 is new Unpack_G (1);
   procedure Unpack_2 is new Unpack_G (2);
   procedure Unpack_3 is new Unpack_G (3);
   procedure Unpack_4 is new Unpack_G (4);
   procedure Unpack_5 is new Unpack_G (5);
   procedure Unpack_6 is new Unpack_G (6);
   procedure Unpack_7 is new Unpack_G (7);
   procedure Unpack_8 is new Unpack_G (8);
   procedure Unpack_9 is new Unpack_G (9);
   procedure Unpack_10 is new Unpack_G (10);
   procedure Unpack_11 is new Unpack_G (11);
   procedure Unpack_12 is new Unpack_G (12);
   procedure Unpack_13 is new Unpack_G (13);
   procedure Unpack_14 is new Unpack_G (14);
   procedure Unpack_15 is new Unpack_G (15);
   procedure Unpack_16 is new Unpack_G (16);
   procedure Unpack_17 is new Unpack_G (17);
   procedure Unpack_18 is new Unpack_G (18);
   procedure Unpack_19 is new Unpack_G (19);
   procedure Unpack_20 is new Unpack_G (20);
   procedure Unpack_21 is new Unpack_G (21);
   procedure Unpack_22 is new Unpack_G (22);
   procedure Unpack_23 is new Unpack_G (23);
   procedure Unpack_24 is new Unpack_G (24);
   procedure Unpack_25 is new Unpack_G (25);
   procedure Unpack_26 is new Unpack_G (26);
   procedure Unpack_27 is new Unpack_G (27);
   procedure Unpack_28 is new Unpack_G (28);
   procedure Unpack_29 is new Unpack_G (29);
   procedure Unpack_30 is new Unpack_G (30);
   procedure Unpack_31 is new Unpack_G (31);
   procedure Unpack_32 is new Unpack_G (32);

   type Unpack_Fn is access procedure (Inp : U64_Vec; Outp : in out I32_Vec; N : I64; Base : U32);
   Unpack_Table : constant array (1 .. 32) of Unpack_Fn :=
     [Unpack_1'Access, Unpack_2'Access, Unpack_3'Access, Unpack_4'Access, Unpack_5'Access, Unpack_6'Access,
      Unpack_7'Access, Unpack_8'Access, Unpack_9'Access, Unpack_10'Access, Unpack_11'Access, Unpack_12'Access,
      Unpack_13'Access, Unpack_14'Access, Unpack_15'Access, Unpack_16'Access, Unpack_17'Access, Unpack_18'Access,
      Unpack_19'Access, Unpack_20'Access, Unpack_21'Access, Unpack_22'Access, Unpack_23'Access, Unpack_24'Access,
      Unpack_25'Access, Unpack_26'Access, Unpack_27'Access, Unpack_28'Access, Unpack_29'Access, Unpack_30'Access,
      Unpack_31'Access, Unpack_32'Access];

   procedure Unpack_Bits (C : Col; Off : I64; W : Natural; N : I64; Base : U32; Outp : in out I32_Vec) is
   begin
      if W = 0 then
         for I in 0 .. N - 1 loop
            Outp (Outp'First + I) := As_I32 (Base);
         end loop;
      else
         Unpack_Table (W) (C.Data (Off .. Off + (N + 63) / 64 * I64 (W)), Outp, N, Base);
      end if;
   end Unpack_Bits;

   procedure Sel_Bits (C : Col; Off : I64; W : Natural; Base : U32; Pos : I32_Vec; N : I64; Outp : in out I32_Vec) is
      Mask : constant U64 := Shift_Left (U64'(1), W) - 1;
   begin
      if W = 0 then
         for I in 0 .. N - 1 loop
            Outp (Outp'First + I) := As_I32 (Base);
         end loop;
         return;
      end if;
      for I in 0 .. N - 1 loop
         declare
            Bit : constant I64 := I64 (Pos (Pos'First + I)) * I64 (W);
            Idx : constant I64 := Off + Bit / 64;
            Sh : constant Natural := Natural (Bit mod 64);
            V : constant U64 := Shift_Right (C.Data (Idx), Sh) or Shift_Left (Shift_Left (C.Data (Idx + 1), 1), 63 - Sh);
         begin
            Outp (Outp'First + I) := As_I32 (U32'Mod (V and Mask) + Base);
         end;
      end loop;
   end Sel_Bits;

   procedure Prefix_Sum (Outp : in out I32_Vec; N : I64; First : I32) is
      V : I32 := First;
   begin
      Outp (Outp'First) := First;
      for I in Outp'First + 1 .. Outp'First + N - 1 loop
         V := V + Outp (I);
         Outp (I) := V;
      end loop;
   end Prefix_Sum;

   ------------------------------------------------------------------------------------------------ VK
   --  Produit scalaire, pour les normes. Seize voies : la composante K va à l'accumulateur K mod 16 ; puis réduction
   --  par moitiés. C'est la forme que le compilateur vectorise sans avoir le droit de réordonner des additions
   --  flottantes.
   type Vk_Vec is array (0 .. VK_DIM - 1) of F32;
   type Vk_Ptr is access all Vk_Vec;
   function To_Vk is new Ada.Unchecked_Conversion (Address, Vk_Ptr);

   function Dot (A, B : Address) return F32 is
      X : constant Vk_Ptr := To_Vk (A);
      Y : constant Vk_Ptr := To_Vk (B);
      S : array (0 .. 15) of F32 := [others => 0.0];
      T : array (0 .. 7) of F32;
      U : array (0 .. 3) of F32;
   begin
      for K in 0 .. VK_DIM / 16 - 1 loop
         for J in S'Range loop
            S (J) := S (J) + X (16 * K + J) * Y (16 * K + J);
         end loop;
      end loop;
      for J in T'Range loop
         pragma Loop_Optimize (No_Unroll, Vector);  --  sans quoi les additions des moitiés restent scalaires
         T (J) := S (J) + S (J + 8);
      end loop;
      for J in U'Range loop
         pragma Loop_Optimize (No_Unroll, Vector);
         U (J) := T (J) + T (J + 4);
      end loop;
      return (U (0) + U (2)) + (U (1) + U (3));
   end Dot;

   --  Tranche transposée (SPEC, 4.9) : la copie va rangée par rangée. Une tranche complète est lue par une table de
   --  rangs (Start), dans une rangée locale qu'aucun pointeur ne désigne : avec un pas constant, ou écrite droit dans
   --  la tranche, dont le compilateur ne sait pas qu'elle ne recouvre pas les vecteurs lus, la boucle reste scalaire ;
   --  ainsi il groupe les lectures, huit valeurs à la fois (docs/V7.md, 52).
   type Tile is array (0 .. VK_DIM * VK_TILE - 1) of F32;  --  rangée K, vecteur J : K * VK_TILE + J
   type Tile_Ptr is access all Tile;
   function To_Tile is new Ada.Unchecked_Conversion (Address, Tile_Ptr);
   type Vectors is array (0 .. VK_TILE * VK_DIM - 1) of F32;  --  les vecteurs de la base, à la suite
   type Vectors_Ptr is access all Vectors;
   function To_Vectors is new Ada.Unchecked_Conversion (Address, Vectors_Ptr);

   type Starts is array (0 .. VK_TILE - 1) of Integer;
   Start : constant Starts := [for J in Starts'Range => J * VK_DIM];  --  rang du vecteur J parmi les valeurs lues
   procedure Vk_Transpose (V : Address; N : I64; T : Address) is
      Src : constant Vectors_Ptr := To_Vectors (V);
      Dst : constant Tile_Ptr := To_Tile (T);
   begin
      if N = VK_TILE then
         declare
            R : array (0 .. VK_TILE - 1) of F32;
         begin
            for K in 0 .. VK_DIM - 1 loop
               for J in R'Range loop
                  R (J) := Src (Start (J) + K);
               end loop;
               for J in R'Range loop
                  Dst (K * VK_TILE + J) := R (J);
               end loop;
            end loop;
         end;
         return;
      end if;
      for K in 0 .. VK_DIM - 1 loop
         for J in 0 .. VK_TILE - 1 loop
            Dst (K * VK_TILE + J) := (if I64 (J) < N then Src (J * VK_DIM + K) else 0.0);
         end loop;
      end loop;
   end Vk_Transpose;

   function Vk_Front return I64 is (2);

   --  Distances d'une requête, puis de deux menées de front, aux VK_TILE vecteurs de la tranche : la composante K de
   --  la requête multiplie la rangée K, et VK_TILE accumulateurs portent les produits scalaires, sans voies ni
   --  réduction ; la boucle intérieure se vectorise sans réordonner un seul calcul. À deux requêtes, chaque rangée,
   --  lue une fois, sert les deux. Les accumulateurs sont des objets locaux, qu'aucun pointeur ne peut désigner.
   type Row is array (0 .. VK_TILE - 1) of F32;
   type Row_Ptr is access all Row;
   function To_Row is new Ada.Unchecked_Conversion (Address, Row_Ptr);
   type Two_Rows is array (0 .. 2 * VK_TILE - 1) of F32;
   type Two_Rows_Ptr is access all Two_Rows;
   function To_Two_Rows is new Ada.Unchecked_Conversion (Address, Two_Rows_Ptr);
   type Two_Queries is array (0 .. 2 * VK_DIM - 1) of F32;
   type Two_Queries_Ptr is access all Two_Queries;
   function To_Two_Queries is new Ada.Unchecked_Conversion (Address, Two_Queries_Ptr);
   type Two_Norms is array (0 .. 1) of F32;
   type Two_Norms_Ptr is access all Two_Norms;
   function To_Two_Norms is new Ada.Unchecked_Conversion (Address, Two_Norms_Ptr);

   procedure Vk_One (T, Q, Norm, Qn, Dist : Address) is
      Tl : constant Tile_Ptr := To_Tile (T);
      X : constant Vk_Ptr := To_Vk (Q);
      Nm : constant Row_Ptr := To_Row (Norm);
      Xn : constant F32 := To_Two_Norms (Qn) (0);
      D : constant Row_Ptr := To_Row (Dist);
      A : Row := [others => 0.0];
      C : F32;
   begin
      for K in 0 .. VK_DIM - 1 loop
         C := X (K);
         for J in Row'Range loop
            A (J) := A (J) + C * Tl (K * VK_TILE + J);
         end loop;
      end loop;
      for J in Row'Range loop
         D (J) := Xn + Nm (J) - 2.0 * A (J);
      end loop;
   end Vk_One;

   procedure Vk_Many (T, Q, Norm, Qn, Dist : Address) is
      Tl : constant Tile_Ptr := To_Tile (T);
      X : constant Two_Queries_Ptr := To_Two_Queries (Q);
      Nm : constant Row_Ptr := To_Row (Norm);
      Xn : constant Two_Norms := To_Two_Norms (Qn).all;
      D : constant Two_Rows_Ptr := To_Two_Rows (Dist);
      A, B : Row := [others => 0.0];
      C, E : F32;
   begin
      for K in 0 .. VK_DIM - 1 loop
         C := X (K);
         E := X (VK_DIM + K);
         for J in Row'Range loop
            A (J) := A (J) + C * Tl (K * VK_TILE + J);
            B (J) := B (J) + E * Tl (K * VK_TILE + J);
         end loop;
      end loop;
      for J in Row'Range loop
         D (J) := Xn (0) + Nm (J) - 2.0 * A (J);
         D (VK_TILE + J) := Xn (1) + Nm (J) - 2.0 * B (J);
      end loop;
   end Vk_Many;

   --  Nombre de distances de la tranche qui ne dépassent pas W.
   function Vk_Reach (Dist : Address; W : F32) return U64 is
      D : constant Row_Ptr := To_Row (Dist);
      C : U32 := 0;
   begin
      for J in Row'Range loop
         C := C + Boolean'Pos (D (J) <= W);
      end loop;
      return U64 (C);
   end Vk_Reach;

   ------------------------------------------------------------------------------------------------ sélection
   --  1 si Lo <= V <= Hi, 0 sinon, par l'arithmétique seule : V - Lo et Hi - V, calculés sur 64 bits, sont tous deux
   --  positifs ou nuls quand V est dans l'intervalle ; le bit de signe de leur « ou » dit le contraire.
   function Between (V, Lo, Hi : I32) return I64 is
     (1 - I64 (Shift_Right (As_U64 (I64 (V) - I64 (Lo)) or As_U64 (I64 (Hi) - I64 (V)), 63)))
     with Inline;

   function Sel_Between (V : I32_Vec; N : I64; Lo, Hi : I32; Base : I64; Pos : in out I32_Vec) return I64 is
      K : I64 := 0;
   begin
      for I in 0 .. N - 1 loop
         Pos (K) := I32 (Base + I);
         K := K + Between (V (I), Lo, Hi);
      end loop;
      return K;
   end Sel_Between;

   function Keep_Between
     (V, Pos_In, Pay_In : I32_Vec; N : I64; Lo, Hi : I32; Pos_Out, Pay_Out : in out I32_Vec) return I64
   is
      K : I64 := 0;
   begin
      for I in 0 .. N - 1 loop
         Pos_Out (K) := Pos_In (I);
         Pay_Out (K) := Pay_In (I);
         K := K + Between (V (I), Lo, Hi);
      end loop;
      return K;
   end Keep_Between;

   ------------------------------------------------------------------------------------------------ agrégation de T1
   procedure T1_Aggregate
     (Agg : in out Agg1_Array; Grp, Qty, Ext, Disc : I32_Vec; Dp, Ch : I64_Vec; Has_Ship : Boolean;
      Ship : I32_Vec; Cut : I32; N : I64; Sel : in out I32_Vec)
   is
      procedure Add (I : I64) with Inline is
         G : Agg1 renames Agg (Integer (Grp (I)));
      begin
         G.Qty := G.Qty + I64 (Qty (I));
         G.Base := G.Base + I64 (Ext (I));
         G.Disc_Price := G.Disc_Price + Dp (I);
         G.Charge := G.Charge + Ch (I);
         G.Disc := G.Disc + I64 (Disc (I));
         G.Count := G.Count + 1;
      end Add;
   begin
      if not Has_Ship then
         for I in 0 .. N - 1 loop
            Add (I);
         end loop;
      else
         for J in 0 .. Sel_Between (Ship, N, I32'First, Cut, 0, Sel) - 1 loop
            Add (I64 (Sel (J)));
         end loop;
      end if;
   end T1_Aggregate;

   ------------------------------------------------------------------------------------------------ partitions
   procedure Parts_Init (P : in out Parts; A : Natural; Tsize : I64) is
   begin
      P.Cur := [others => Null_Address];
      P.Lim := [others => Null_Address];
      P.Head := [others => Null_Address];
      P.Tail := [others => Null_Address];
      P.Tsize := Tsize;
      P.Arena := A;
   end Parts_Init;

   function Parts_Chunk (P : in out Parts; K : Natural) return Address is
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
      P.Lim (K) := P.Cur (K) + Storage_Offset (CHUNK / P.Tsize * P.Tsize);
      return P.Cur (K);
   end Parts_Chunk;

   function Parts_Push (P : in out Parts; K : Natural) return Address is
      T : Address := P.Cur (K);
   begin
      if T = P.Lim (K) then
         T := Parts_Chunk (P, K);
      end if;
      P.Cur (K) := T + Storage_Offset (P.Tsize);
      return T;
   end Parts_Push;

   procedure Parts_Close (P : in out Parts) is
   begin
      for K in 0 .. NPART - 1 loop
         if P.Tail (K) /= Null_Address then
            To_Chunk (P.Tail (K)).Used := I32 (P.Cur (K) - (P.Tail (K) + 64));
         end if;
      end loop;
   end Parts_Close;

   ------------------------------------------------------------------------------------------------ sans objet ici
   procedure Prefetch (A : Address) is null;
   function Search_Step return I64 is (0);
   function Search_Candidates (P : Address; M : I64; C0, C1 : U8) return U64 is (0);

end Level;
