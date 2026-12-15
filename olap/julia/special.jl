# v7 : niveau spécialisé du banc OLAP en Julia (olap/SPEC.md, 7). Inclus par olap.jl à la place de portable.jl quand
# le lanceur olap_s le demande. Même plan, mêmes structures, mêmes fonctions de hachage ; AVX-512 (F, BW, DQ, VL, VBMI).
#
#   0. décodage : seize valeurs à la fois, par permutation d'octets et décalages variables ; aux positions retenues,
#      huit valeurs à la fois, leurs mots lus par rassemblement (la référence laisse cette boucle à son compilateur,
#      qui la vectorise ainsi ; celui de Julia ne le fait pas) ;
#   1. sélection : comparaison de 16 valeurs et compression des positions retenues (vpcompressd) ;
#   2. agrégation de T1 : sommes masquées par groupe, huit lignes à la fois ;
#   3. recherche de sous-chaîne : premier et dernier octet de l'aiguille comparés à 64 positions à la fois ;
#   4. répartition : un tampon de 64 octets par partition, vidé par une écriture non temporelle ;
#   5. préchargement des cases et des octets à venir dans les agrégations et les sondes (dans olap.jl, sous SPECIAL) ;
#   6. VK : la tranche transposée par registres, quatre requêtes de front, le masque d'une comparaison ; pour les
#      normes, le produit scalaire à seize voies dans un registre, multiplication et addition fusionnées ;
#   7. somme préfixe des blocs en deltas : seize valeurs à la fois, par décalages de voies.
#
# Julia a le type vectoriel, pas les opérations : un n-uplet de VecElement est un registre, que unsafe_load et
# unsafe_store! lisent et écrivent sans alignement, mais la bibliothèque de base n'offre rien pour calculer dessus.
# Chaque opération est donc écrite en IR de LLVM (Base.llvmcall), une fois, pour tout nombre de voies et tout type
# d'entier : son texte est bâti à la compilation de la méthode (fonction @generated).
using Base.Cartesian: @nexprs, @ntuple

const LEVEL = "s"
const AHEAD = 16  # tuples d'avance pour le préchargement
const SEARCH_STEP = 64

const Vec{N,T} = NTuple{N,VecElement{T}}
const IOTA16 = ntuple(i -> VecElement(Int32(i - 1)), 16)

ir_type(N, T) = "<$N x i$(8 * sizeof(T))>"
mask_type(N) = N == 8 ? UInt8 : N == 16 ? UInt16 : UInt64  # un bit par voie
binary(op, N, T) = :(Base.llvmcall($("%r = $op $(ir_type(N, T)) %0, %1\nret $(ir_type(N, T)) %r"),
                                   Vec{$N,$T}, Tuple{Vec{$N,$T},Vec{$N,$T}}, a, b))
compare(cond, N, T) = :(Base.llvmcall($("%c = icmp $cond $(ir_type(N, T)) %0, %1\n%r = bitcast <$N x i1> %c to i$N\nret i$N %r"),
                                      $(mask_type(N)), Tuple{Vec{$N,$T},Vec{$N,$T}}, a, b))

@inline vfill(::Val{N}, x::T) where {N,T} = ntuple(_ -> VecElement(x), Val(N))
@inline vload(::Type{Vec{N,T}}, p::Ptr) where {N,T} = unsafe_load(Ptr{Vec{N,T}}(p))
@inline vstore(p::Ptr, v::Vec{N,T}) where {N,T} = unsafe_store!(Ptr{Vec{N,T}}(p), v)

@generated vadd(a::Vec{N,T}, b::Vec{N,T}) where {N,T} = binary("add", N, T)
@generated vsub(a::Vec{N,T}, b::Vec{N,T}) where {N,T} = binary("sub", N, T)
@generated vmul(a::Vec{N,T}, b::Vec{N,T}) where {N,T} = binary("mul", N, T)
@generated vand(a::Vec{N,T}, b::Vec{N,T}) where {N,T} = binary("and", N, T)
@generated vor(a::Vec{N,T}, b::Vec{N,T}) where {N,T} = binary("or", N, T)
@generated vshl(a::Vec{N,T}, b::Vec{N,T}) where {N,T} = binary("shl", N, T)   # décalages : voie par voie
@generated vshr(a::Vec{N,T}, b::Vec{N,T}) where {N,T} = binary("lshr", N, T)
@generated veq(a::Vec{N,T}, b::Vec{N,T}) where {N,T} = compare("eq", N, T)    # comparaisons : le masque des voies
@generated vge(a::Vec{N,T}, b::Vec{N,T}) where {N,T} = compare("sge", N, T)   # qui les vérifient
@generated vle(a::Vec{N,T}, b::Vec{N,T}) where {N,T} = compare("sle", N, T)

# Les mêmes bits vus avec d'autres voies.
@generated function vcast(::Type{Vec{M,S}}, x::Vec{N,T}) where {M,S,N,T}
    ir = "%r = bitcast $(ir_type(N, T)) %0 to $(ir_type(M, S))\nret $(ir_type(M, S)) %r"
    return :(Base.llvmcall($ir, Vec{M,S}, Tuple{Vec{N,T}}, x))
end
@inline vwiden(x::Vec{8,Int32}) =  # huit entiers de 32 bits étendus à 64, avec leur signe ; vnarrow : l'inverse
    Base.llvmcall("%r = sext <8 x i32> %0 to <8 x i64>\nret <8 x i64> %r", Vec{8,Int64}, Tuple{Vec{8,Int32}}, x)
@inline vnarrow(x::Vec{8,Int64}) =
    Base.llvmcall("%r = trunc <8 x i64> %0 to <8 x i32>\nret <8 x i32> %r", Vec{8,Int32}, Tuple{Vec{8,Int64}}, x)
@inline masked_add(acc::Vec{8,Int64}, m::UInt8, x::Vec{8,Int64}) = Base.llvmcall("""
    %m = bitcast i8 %1 to <8 x i1>
    %s = add <8 x i64> %0, %2
    %r = select <8 x i1> %m, <8 x i64> %s, <8 x i64> %0
    ret <8 x i64> %r""", Vec{8,Int64}, Tuple{Vec{8,Int64},UInt8,Vec{8,Int64}}, acc, m, x)  # acc + x dans les voies de m
@inline vsum(x::Vec{8,Int64}) = Base.llvmcall(("""
    declare i64 @llvm.vector.reduce.add.v8i64(<8 x i64>)
    define i64 @entry(<8 x i64> %0) alwaysinline {
        %r = call i64 @llvm.vector.reduce.add.v8i64(<8 x i64> %0)
        ret i64 %r
    }""", "entry"), Int64, Tuple{Vec{8,Int64}}, x)
# Octets de x aux rangs donnés par idx (vpermb).
@inline permute_bytes(x::Vec{64,UInt8}, idx::Vec{64,UInt8}) = Base.llvmcall(("""
    declare <64 x i8> @llvm.x86.avx512.permvar.qi.512(<64 x i8>, <64 x i8>)
    define <64 x i8> @entry(<64 x i8> %0, <64 x i8> %1) alwaysinline {
        %r = call <64 x i8> @llvm.x86.avx512.permvar.qi.512(<64 x i8> %0, <64 x i8> %1)
        ret <64 x i8> %r
    }""", "entry"), Vec{64,UInt8}, Tuple{Vec{64,UInt8},Vec{64,UInt8}}, x, idx)
# Mots de 64 bits aux rangs idx à partir de p, dans les voies de m (vpgatherqq).
@inline gather(p::Ptr{UInt64}, idx::Vec{8,Int64}, m::UInt8) = Base.llvmcall(("""
    declare <8 x i64> @llvm.masked.gather.v8i64.v8p0(<8 x ptr>, i32, <8 x i1>, <8 x i64>)
    define <8 x i64> @entry(i64 %0, <8 x i64> %1, i8 %2) alwaysinline {
        %p = inttoptr i64 %0 to ptr
        %a = getelementptr i64, ptr %p, <8 x i64> %1
        %m = bitcast i8 %2 to <8 x i1>
        %r = call <8 x i64> @llvm.masked.gather.v8i64.v8p0(<8 x ptr> %a, i32 8, <8 x i1> %m, <8 x i64> zeroinitializer)
        ret <8 x i64> %r
    }""", "entry"), Vec{8,Int64}, Tuple{UInt,Vec{8,Int64},UInt8}, UInt(p), idx, m)
# Écrit à la suite, à partir de p, les voies de x que retient le masque (vpcompressd).
@inline compress_store(p::Ptr{Int32}, m::UInt16, x::Vec{16,Int32}) = Base.llvmcall(("""
    declare void @llvm.masked.compressstore.v16i32(<16 x i32>, ptr, <16 x i1>)
    define void @entry(i64 %0, i16 %1, <16 x i32> %2) alwaysinline {
        %p = inttoptr i64 %0 to ptr
        %m = bitcast i16 %1 to <16 x i1>
        call void @llvm.masked.compressstore.v16i32(<16 x i32> %2, ptr %p, <16 x i1> %m)
        ret void
    }""", "entry"), Cvoid, Tuple{UInt,UInt16,Vec{16,Int32}}, UInt(p), m, x)
# Écriture non temporelle de 64 octets à une adresse alignée : ils ne passent pas par le cache.
@inline stream_store(p::Ptr{UInt8}, x::Vec{8,Int64}) = Base.llvmcall(("""
    define void @entry(i64 %0, <8 x i64> %1) alwaysinline {
        %p = inttoptr i64 %0 to ptr
        store <8 x i64> %1, ptr %p, align 64, !nontemporal !0
        ret void
    }
    !0 = !{i32 1}""", "entry"), Cvoid, Tuple{UInt,Vec{8,Int64}}, UInt(p), x)
@inline sfence() = Base.llvmcall(("""
    declare void @llvm.x86.sse.sfence()
    define void @entry() alwaysinline {
        call void @llvm.x86.sse.sfence()
        ret void
    }""", "entry"), Cvoid, Tuple{})
@inline prefetch(p::Ptr) = Base.llvmcall(("""
    declare void @llvm.prefetch.p0(ptr, i32, i32, i32)
    define void @entry(i64 %0) alwaysinline {
        %p = inttoptr i64 %0 to ptr
        call void @llvm.prefetch.p0(ptr %p, i32 0, i32 3, i32 1)
        ret void
    }""", "entry"), Cvoid, Tuple{UInt}, UInt(p))

# ------------------------------------------------------------------------------------------------ 0. décodage
# Une routine par largeur, engendrée à partir de la largeur, comme au niveau portable. Seize valeurs à la fois
# (largeur de 25 bits au plus) : elles occupent 2 x largeur octets ; une permutation d'octets amène dans chaque voie
# de 32 bits les 4 octets où commence sa valeur, un décalage variable la cale, un masque la borne. Au-delà de 25
# bits : huit valeurs à la fois dans des voies de 64 bits. Rangs et décalages sont des constantes de la routine ;
# 64 octets sont lus à chaque pas : la colonne chargée en a 64 de marge après sa fin.
@generated function unpack_s(::Val{W}, p::Ptr{UInt8}, out::Ptr{Int32}, n::Int, base::Int32) where {W}
    lanes, bytes = W <= 25 ? (16, 4) : (8, 8)
    T = W <= 25 ? Int32 : Int64
    idx = ntuple(i -> VecElement(UInt8(((((i - 1) ÷ bytes) * W) >> 3) + (i - 1) % bytes)), 64)
    sh = ntuple(j -> VecElement(T(((j - 1) * W) & 7)), lanes)
    mask = T((Int64(1) << W) - 1)
    value = :(vand(vshr(vcast(Vec{$lanes,$T}, permute_bytes(vload(Vec{64,UInt8}, p), $idx)), $sh), vfill(Val($lanes), $mask)))
    return quote
        b = vfill(Val($lanes), base)
        i = 0
        while i < n
            vstore(out + 4i, vadd($(W <= 25 ? value : :(vnarrow($value))), b))
            p += $((lanes * W) >> 3)
            i += $lanes
        end
        return nothing
    end
end

# Appel de la routine de la largeur w : une suite de tests engendrée, sans appel dynamique.
@generated function unpack_s_dispatch(w::Int, p::Ptr{UInt8}, out::Ptr{Int32}, n::Int, base::Int32)
    ex = :(nothing)
    for k in 32:-1:1
        ex = :(w == $k ? unpack_s($(Val(k)), p, out, n, base) : $ex)
    end
    return ex
end

# Décode n valeurs de w bits, compactées à partir du mot inp, et leur ajoute base ; écrit des groupes entiers de 16.
@inline function unpack_bits(inp::Ptr{UInt64}, w::Int, n::Int, base::UInt32, out::Ptr{Int32})
    if w == 0
        v = vfill(Val(16), base % Int32)
        i = 0
        while i < n
            vstore(out + 4i, v)
            i += 16
        end
        return nothing
    end
    unpack_s_dispatch(w, Ptr{UInt8}(inp), out, n, base % Int32)
    return nothing
end

# Voies qui portent encore une ligne, quand il en reste left.
@inline live8(left::Int) = left >= 8 ? 0xff : (0x01 << left) - 0x01
@inline live16(left::Int) = left >= 16 ? 0xffff : (0x0001 << left) - 0x0001

# Les mêmes valeurs aux positions pos (rangs à partir du mot inp), dans l'ordre : out[i] est celle de pos[i]. Huit
# positions à la fois : les deux mots où tient chaque valeur sont lus par rassemblement.
@inline function sel_bits(inp::Ptr{UInt64}, w::Int, base0::UInt32, pos::Ptr{Int32}, n::Int, out::Ptr{Int32})
    base = vfill(Val(8), base0 % Int32)
    vw, mask = vfill(Val(8), Int64(w)), vfill(Val(8), (Int64(1) << w) - 1)
    c1, c6, c63 = vfill(Val(8), Int64(1)), vfill(Val(8), Int64(6)), vfill(Val(8), Int64(63))
    i = 0
    while i < n
        live = w == 0 ? 0x00 : live8(n - i)  # largeur nulle : rien n'est lu, toutes les valeurs sont la base
        bit = vmul(vwiden(vload(Vec{8,Int32}, pos + 4i)), vw)
        idx, sh = vshr(bit, c6), vand(bit, c63)
        v = vor(vshr(gather(inp, idx, live), sh), vshl(vshl(gather(inp + 8, idx, live), c1), vsub(c63, sh)))
        vstore(out + 4i, vadd(vnarrow(vand(v, mask)), base))
        i += 8
    end
    return nothing
end

# ------------------------------------------------------------------------------------------------ 7. somme préfixe
# Voies décalées de K rangs vers le haut, les K premières à zéro.
@generated function lanes_up(x::Vec{16,Int32}, ::Val{K}) where {K}
    idx = join(("i32 " * string(j >= K ? j - K : 16) for j in 0:15), ", ")
    ir = "%r = shufflevector <16 x i32> %0, <16 x i32> zeroinitializer, <16 x i32> <$idx>\nret <16 x i32> %r"
    return :(Base.llvmcall($ir, Vec{16,Int32}, Tuple{Vec{16,Int32}}, x))
end

# Deltas : out porte les écarts d'un vecteur de n lignes ; il reçoit ses valeurs, la première étant celle du jalon.
# Seize valeurs à la fois : quatre additions du registre décalé de 1, 2, 4 puis 8 voies, plus la dernière valeur du
# registre d'avant. Écrit des groupes entiers de 16.
@inline function prefix_sum(out::Ptr{Int32}, n::Int, first::Int32)
    put!(out, 0, first)
    carry = vfill(Val(16), Int32(0))
    i = 0
    while i < n
        x = vload(Vec{16,Int32}, out + 4i)
        x = vadd(x, lanes_up(x, Val(1)))
        x = vadd(x, lanes_up(x, Val(2)))
        x = vadd(x, lanes_up(x, Val(4)))
        x = vadd(x, lanes_up(x, Val(8)))
        x = vadd(x, carry)
        vstore(out + 4i, x)
        carry = vfill(Val(16), x[16].value)
        i += 16
    end
    return nothing
end

# ------------------------------------------------------------------------------------------------ 6. VK
@inline fmadd(a::Vec{16,Float32}, b::Vec{16,Float32}, c::Vec{16,Float32}) = Base.llvmcall(("""
    declare <16 x float> @llvm.fma.v16f32(<16 x float>, <16 x float>, <16 x float>)
    define <16 x float> @entry(<16 x float> %0, <16 x float> %1, <16 x float> %2) alwaysinline {
        %r = call <16 x float> @llvm.fma.v16f32(<16 x float> %0, <16 x float> %1, <16 x float> %2)
        ret <16 x float> %r
    }""", "entry"), Vec{16,Float32}, Tuple{Vec{16,Float32},Vec{16,Float32},Vec{16,Float32}}, a, b, c)
@inline fsum(x::Vec{16,Float32}) = Base.llvmcall(("""
    declare float @llvm.vector.reduce.fadd.v16f32(float, <16 x float>)
    define float @entry(<16 x float> %0) alwaysinline {
        %r = call reassoc float @llvm.vector.reduce.fadd.v16f32(float -0.0, <16 x float> %0)
        ret float %r
    }""", "entry"), Float32, Tuple{Vec{16,Float32}}, x)  # les seize voies, additionnées par moitiés

# Produit scalaire de deux vecteurs de VK : seize voies dans un registre, multiplication et addition fusionnées. Il
# ne sert qu'aux normes.
@inline function dot(a::Ptr{Float32}, b::Ptr{Float32})
    s = vfill(Val(16), 0.0f0)
    @nexprs 8 k -> s = fmadd(vload(Vec{16,Float32}, a + 64 * (k - 1)), vload(Vec{16,Float32}, b + 64 * (k - 1)), s)
    return fsum(s)
end

# Tranche transposée (SPEC, 4.9) : t porte les 64 vecteurs d'une tranche composante par composante, quatre registres
# par rangée. Seize vecteurs sur seize composantes se transposent dans les registres : voies entrelacées par paires,
# puis par quatre, puis quarts de registre échangés ; chaque étape est un mélange de deux registres à indices
# constants (shuffle2), dont le compilateur tire l'instruction.
const VK_FRONT = 4  # requêtes menées de front devant une tranche
const F16 = Vec{16,Float32}
@generated function shuffle2(a::F16, b::F16, ::Val{I}) where {I}
    ir = "%r = shufflevector <16 x float> %0, <16 x float> %1, <16 x i32> <$(join(("i32 $i" for i in I), ", "))>\n" *
         "ret <16 x float> %r"
    return :(Base.llvmcall($ir, F16, Tuple{F16,F16}, a, b))
end
@inline fadd(a::F16, b::F16) = Base.llvmcall("%r = fadd <16 x float> %0, %1\nret <16 x float> %r", F16, Tuple{F16,F16}, a, b)
@inline fle(a::F16, b::F16) = Base.llvmcall(  # masque des voies où a ne dépasse pas b
    "%c = fcmp ole <16 x float> %0, %1\n%r = bitcast <16 x i1> %c to i16\nret i16 %r", UInt16, Tuple{F16,F16}, a, b)
const PAIRS_LOW = Val((0, 16, 1, 17, 4, 20, 5, 21, 8, 24, 9, 25, 12, 28, 13, 29))
const PAIRS_HIGH = Val((2, 18, 3, 19, 6, 22, 7, 23, 10, 26, 11, 27, 14, 30, 15, 31))
const FOURS_LOW = Val((0, 1, 16, 17, 4, 5, 20, 21, 8, 9, 24, 25, 12, 13, 28, 29))
const FOURS_HIGH = Val((2, 3, 18, 19, 6, 7, 22, 23, 10, 11, 26, 27, 14, 15, 30, 31))
const QUARTERS_EVEN = Val((0, 1, 2, 3, 8, 9, 10, 11, 16, 17, 18, 19, 24, 25, 26, 27))
const QUARTERS_ODD = Val((4, 5, 6, 7, 12, 13, 14, 15, 20, 21, 22, 23, 28, 29, 30, 31))
@inline function transpose16(r::NTuple{16,F16})
    @nexprs 8 i -> begin
        t_{2i-1} = shuffle2(r[2i-1], r[2i], PAIRS_LOW)
        t_{2i} = shuffle2(r[2i-1], r[2i], PAIRS_HIGH)
    end
    @nexprs 4 g -> begin
        u_{4g-3} = shuffle2(t_{4g-3}, t_{4g-1}, FOURS_LOW)
        u_{4g-2} = shuffle2(t_{4g-3}, t_{4g-1}, FOURS_HIGH)
        u_{4g-1} = shuffle2(t_{4g-2}, t_{4g}, FOURS_LOW)
        u_{4g} = shuffle2(t_{4g-2}, t_{4g}, FOURS_HIGH)
    end
    @nexprs 4 e -> begin
        ablo_e = shuffle2(u_e, u_{e+4}, QUARTERS_EVEN)
        abhi_e = shuffle2(u_e, u_{e+4}, QUARTERS_ODD)
        cdlo_e = shuffle2(u_{e+8}, u_{e+12}, QUARTERS_EVEN)
        cdhi_e = shuffle2(u_{e+8}, u_{e+12}, QUARTERS_ODD)
        o_e = shuffle2(ablo_e, cdlo_e, QUARTERS_EVEN)
        o_{e+4} = shuffle2(abhi_e, cdhi_e, QUARTERS_EVEN)
        o_{e+8} = shuffle2(ablo_e, cdlo_e, QUARTERS_ODD)
        o_{e+12} = shuffle2(abhi_e, cdhi_e, QUARTERS_ODD)
    end
    return @ntuple 16 i -> o_i
end
function vk_transpose(v::Ptr{Float32}, n::Int, t::Ptr{Float32})
    if n < VK_TILE  # tranche incomplète, la dernière d'une table : copie, complétée par des zéros
        for k in 0:VK_DIM-1, j in 0:VK_TILE-1
            put!(t, k * VK_TILE + j, j < n ? at(v, j * VK_DIM + k) : 0.0f0)
        end
        return nothing
    end
    for jb in 0:16:VK_TILE-1, kb in 0:16:VK_DIM-1
        r = transpose16(@ntuple 16 i -> vload(F16, v + 4 * ((jb + i - 1) * VK_DIM + kb)))
        @nexprs 16 d -> vstore(t + 4 * ((kb + d - 1) * VK_TILE + jb), r[d])
    end
    return nothing
end

# Distances d'une requête, puis de quatre menées de front, aux 64 vecteurs de la tranche. Chaque composante d'une
# requête, diffusée dans un registre, multiplie une rangée de t ; quatre registres d'accumulateurs par requête sont
# ses 64 produits scalaires, sans réduction. À quatre requêtes, chaque rangée, lue une fois, sert les quatre.
function vk_one(t::Ptr{Float32}, q::Ptr{Float32}, norm::Ptr{Float32}, qn::Ptr{Float32}, dist::Ptr{Float32})
    @nexprs 4 i -> s_i = vfill(Val(16), 0.0f0)
    for k in 0:VK_DIM-1
        x, r = vfill(Val(16), at(q, k)), t + 4 * VK_TILE * k
        @nexprs 4 i -> s_i = fmadd(x, vload(F16, r + 64 * (i - 1)), s_i)
    end
    two, n = vfill(Val(16), -2.0f0), vfill(Val(16), at(qn, 0))
    @nexprs 4 i -> vstore(dist + 64 * (i - 1), fmadd(two, s_i, fadd(n, vload(F16, norm + 64 * (i - 1)))))
    return nothing
end
function vk_front(t::Ptr{Float32}, q::Ptr{Float32}, norm::Ptr{Float32}, qn::Ptr{Float32}, dist::Ptr{Float32})
    @nexprs 16 i -> s_i = vfill(Val(16), 0.0f0)
    for k in 0:VK_DIM-1
        r = t + 4 * VK_TILE * k
        @nexprs 4 i -> t_i = vload(F16, r + 64 * (i - 1))
        @nexprs 4 z -> begin
            x_z = vfill(Val(16), at(q, (z - 1) * VK_DIM + k))
            @nexprs 4 i -> s_{4z+i-4} = fmadd(x_z, t_i, s_{4z+i-4})
        end
    end
    two = vfill(Val(16), -2.0f0)
    @nexprs 4 z -> begin
        n_z = vfill(Val(16), at(qn, z - 1))
        @nexprs 4 i -> vstore(dist + 4 * VK_TILE * (z - 1) + 64 * (i - 1),
                              fmadd(two, s_{4z+i-4}, fadd(n_z, vload(F16, norm + 64 * (i - 1)))))
    end
    return nothing
end

# Masque des distances de la tranche qui ne dépassent pas w : un bit par vecteur.
@inline function vk_mask(dist::Ptr{Float32}, w::Float32)
    x = vfill(Val(16), w)
    m = UInt64(0)
    @nexprs 4 i -> m |= UInt64(fle(vload(F16, dist + 64 * (i - 1)), x)) << (16 * (i - 1))
    return m
end

# ------------------------------------------------------------------------------------------------ 1. sélection
@inline between(x::Vec{16,Int32}, lo::Vec{16,Int32}, hi::Vec{16,Int32}, left::Int) = vge(x, lo) & vle(x, hi) & live16(left)

# Positions (base + i) des valeurs v[i] comprises entre lo et hi, bornes comprises.
@inline function sel_between(v::Ptr{Int32}, n::Int, lo::Int32, hi::Int32, base::Int, pos::Ptr{Int32})
    vlo, vhi, step = vfill(Val(16), lo), vfill(Val(16), hi), vfill(Val(16), Int32(16))
    idx = vadd(vfill(Val(16), base % Int32), IOTA16)
    k = 0
    i = 0
    while i < n
        m = between(vload(Vec{16,Int32}, v + 4i), vlo, vhi, n - i)
        compress_store(pos + 4k, m, idx)
        k += count_ones(m)
        idx = vadd(idx, step)
        i += 16
    end
    return k
end

# Parmi n entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi.
@inline function keep_between(v::Ptr{Int32}, pos_in::Ptr{Int32}, pay_in::Ptr{Int32}, n::Int, lo::Int32, hi::Int32,
                              pos_out::Ptr{Int32}, pay_out::Ptr{Int32})
    vlo, vhi = vfill(Val(16), lo), vfill(Val(16), hi)
    k = 0
    i = 0
    while i < n
        m = between(vload(Vec{16,Int32}, v + 4i), vlo, vhi, n - i)
        compress_store(pos_out + 4k, m, vload(Vec{16,Int32}, pos_in + 4i))
        compress_store(pay_out + 4k, m, vload(Vec{16,Int32}, pay_in + 4i))
        k += count_ones(m)
        i += 16
    end
    return k
end

# ------------------------------------------------------------------------------------------------ 2. agrégation de T1
# Huit lignes à la fois : pour chacun des six groupes, un masque et cinq additions masquées. Les trente accumulateurs
# sont trente variables (les six groupes sont déroulés par @nexprs) : chacune tient dans un registre.
@noinline function t1_aggregate(agg::Ptr{Int64}, grp::Ptr{Int32}, qty::Ptr{Int32}, ext::Ptr{Int32}, disc::Ptr{Int32},
                                dp::Ptr{Int64}, ch::Ptr{Int64}, ship::Ptr{Int32}, cut::Int32, n::Int, sel::Ptr{Int32})
    zero, vcut = vfill(Val(8), Int64(0)), vfill(Val(8), cut)
    @nexprs 6 g -> (q_g = zero; e_g = zero; x_g = zero; y_g = zero; d_g = zero; n_g = 0)
    i = 0
    while i < n
        live = live8(n - i)
        if ship != C_NULL
            live &= vle(vload(Vec{8,Int32}, ship + 4i), vcut)
        end
        g8 = vload(Vec{8,Int32}, grp + 4i)
        q = vwiden(vload(Vec{8,Int32}, qty + 4i))
        e = vwiden(vload(Vec{8,Int32}, ext + 4i))
        d = vwiden(vload(Vec{8,Int32}, disc + 4i))
        x, y = vload(Vec{8,Int64}, dp + 8i), vload(Vec{8,Int64}, ch + 8i)
        @nexprs 6 g -> begin
            m = veq(g8, vfill(Val(8), Int32(g - 1))) & live
            q_g = masked_add(q_g, m, q)
            e_g = masked_add(e_g, m, e)
            x_g = masked_add(x_g, m, x)
            y_g = masked_add(y_g, m, y)
            d_g = masked_add(d_g, m, d)
            n_g += count_ones(m)
        end
        i += 8
    end
    @nexprs 6 g -> begin
        a = agg + 64 * (g - 1)
        put!(a, 0, at(a, 0) + vsum(q_g))
        put!(a, 1, at(a, 1) + vsum(e_g))
        put!(a, 2, at(a, 2) + vsum(x_g))
        put!(a, 3, at(a, 3) + vsum(y_g))
        put!(a, 4, at(a, 4) + vsum(d_g))
        put!(a, 5, at(a, 5) + n_g)
    end
    return nothing
end

# ------------------------------------------------------------------------------------------------ 3. sous-chaînes
# Candidates parmi les 64 positions qui partent de p : premier octet de l'aiguille en p + i, dernier en p + i + m - 1.
@inline search_candidates(p::Ptr{UInt8}, m::Int, c0::UInt8, c1::UInt8) =
    veq(vload(Vec{64,UInt8}, p), vfill(Val(64), c0)) & veq(vload(Vec{64,UInt8}, p + m - 1), vfill(Val(64), c1))

# ------------------------------------------------------------------------------------------------ 4. répartition
# Tampons d'un fil : pour chaque partition, une liste de morceaux pris dans son arène (64 octets d'en-tête : adresse
# du suivant, puis octets utilisés sur 32 bits ; puis CHUNK octets de tuples), et un tampon de 64 octets. Plein, le
# tampon part d'un trait dans le morceau, sans passer par le cache. La taille d'un tuple divise 64.
mutable struct Parts
    cur::Vector{Ptr{UInt8}}
    lim::Vector{Ptr{UInt8}}
    head::Vector{Ptr{UInt8}}
    tail::Vector{Ptr{UInt8}}
    tsize::Int
    wc::Ptr{UInt8}    # les NPART tampons
    held::Ptr{UInt8}  # octets tenus par chaque tampon
    arena::Arena
    Parts() = new(fill(Ptr{UInt8}(0), NPART), fill(Ptr{UInt8}(0), NPART), fill(Ptr{UInt8}(0), NPART),
                  fill(Ptr{UInt8}(0), NPART), 0, C_NULL, C_NULL)
end

function parts_init!(p::Parts, a::Arena, tsize::Int)
    if p.wc == C_NULL
        p.wc = huge_alloc(65 * NPART)
        p.held = p.wc + 64 * NPART
    end
    fill!(p.cur, C_NULL)
    fill!(p.lim, C_NULL)
    fill!(p.head, C_NULL)
    fill!(p.tail, C_NULL)
    ccall(:memset, Ptr{Cvoid}, (Ptr{Cvoid}, Cint, Csize_t), p.held, 0, NPART)
    p.tsize = tsize
    p.arena = a
    return p
end

function parts_chunk!(p::Parts, k::Int)
    c = alloc(p.arena, 64 + CHUNK)
    unsafe_store!(Ptr{Ptr{UInt8}}(c), Ptr{UInt8}(0))
    unsafe_store!(Ptr{UInt32}(c + 8), UInt32(0))
    @inbounds begin
        tail = p.tail[k]
        if tail != C_NULL
            unsafe_store!(Ptr{UInt32}(tail + 8), (p.cur[k] - (tail + 64)) % UInt32)
            unsafe_store!(Ptr{Ptr{UInt8}}(tail), c)
        else
            p.head[k] = c
        end
        p.tail[k] = c
        p.cur[k] = c + 64
        p.lim[k] = c + 64 + CHUNK
        return p.cur[k]
    end
end

# Adresse du prochain tuple de la partition k (comptée à partir de zéro) : dans son tampon.
@inline function parts_push!(p::Parts, k0::Int)
    w = p.wc + 64 * k0
    f = Int(at(p.held, k0))
    if f == 64  # tampon plein : il est vidé avant de resservir
        k = k0 + 1
        @inbounds begin
            t = p.cur[k]
            if t == p.lim[k]
                t = parts_chunk!(p, k)
            end
            stream_store(t, vload(Vec{8,Int64}, w))
            p.cur[k] = t + 64
        end
        f = 0
    end
    put!(p.held, k0, (f + p.tsize) % UInt8)
    return w + f
end

function parts_close!(p::Parts)
    @inbounds for k in 1:NPART
        f = Int(at(p.held, k - 1))
        if f != 0
            t = p.cur[k]
            if t == p.lim[k]
                t = parts_chunk!(p, k)
            end
            ccall(:memcpy, Ptr{Cvoid}, (Ptr{Cvoid}, Ptr{Cvoid}, Csize_t), t, p.wc + 64 * (k - 1), f)
            p.cur[k] = t + f
            put!(p.held, k - 1, 0x00)
        end
        tail = p.tail[k]
        tail != C_NULL && unsafe_store!(Ptr{UInt32}(tail + 8), (p.cur[k] - (tail + 64)) % UInt32)
    end
    sfence()
    return nothing
end
