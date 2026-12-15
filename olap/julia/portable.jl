# v7 : niveau portable du banc OLAP en Julia (olap/SPEC.md, 7). Inclus par olap.jl : les primitives qui ont deux
# formes, ici sans vectorisation explicite ni construction propre à une famille de processeurs ; special.jl définit
# les mêmes, sous les mêmes noms.
const LEVEL = "p"

# ------------------------------------------------------------------------------------------------ décodage
# Une routine par largeur, engendrée à partir de la largeur (fonction @generated) : un groupe de 64 valeurs occupe
# « largeur » mots ; les positions sont des constantes, et le texte de la routine est la suite des 64 affectations.
# Rien ne dit au compilateur que les deux pointeurs ne se recouvrent pas ; la forme retenue pour chaque largeur est
# celle qu'il vectorise le mieux, mesurée par largeur :
#   * 8, 16 et 32 bits : le bloc est un tableau d'entiers de cette taille, lu par une boucle (@simd ivdep) ;
#   * 5 bits au plus : les mots du groupe sont lus d'abord, ses valeurs écrites ensuite ;
#   * autres largeurs : chaque valeur lit son mot, ou ses deux mots quand elle est à cheval.
@generated function unpack_w(::Val{W}, inp::Ptr{UInt64}, out::Ptr{Int32}, n::Int, base::UInt32) where {W}
    if W in (8, 16, 32)
        T = W == 8 ? UInt8 : W == 16 ? UInt16 : UInt32
        return quote
            v = Ptr{$T}(inp)
            @simd ivdep for j in 1:(n + 63) & ~63
                unsafe_store!(out, ((unsafe_load(v, j) % UInt32) + base) % Int32, j)
            end
            return nothing
        end
    end
    mask = (UInt64(1) << W) - UInt64(1)
    first = W <= 5
    word = [first ? Symbol(:w, k) : :(unsafe_load(i, $(k + 1))) for k in 0:W]
    body = Expr(:block)
    if first
        for k in 0:(64 % W == 0 ? W - 1 : W)
            push!(body.args, :($(word[k + 1]) = unsafe_load(i, $(k + 1))))
        end
    end
    for j in 0:63
        idx, sh = (j * W) >> 6, (j * W) & 63
        v = if 64 % W == 0 || (!first && sh + W <= 64)
            :($(word[idx + 1]) >> $sh)
        else
            :(($(word[idx + 1]) >> $sh) | (($(word[idx + 2]) << 1) << $(63 - sh)))
        end
        push!(body.args, :(unsafe_store!(o, ((($v & $mask) % UInt32) + base) % Int32, $(j + 1))))
    end
    return quote
        i = inp
        o = out
        g = 0
        while g < n
            $body
            i += $(8 * W)
            o += 256
            g += 64
        end
        return nothing
    end
end

# Appel de la routine de la largeur w : une suite de tests engendrée, sans appel dynamique.
@generated function unpack_dispatch(w::Int, inp::Ptr{UInt64}, out::Ptr{Int32}, n::Int, base::UInt32)
    ex = :(nothing)
    for k in 32:-1:1
        ex = :(w == $k ? unpack_w($(Val(k)), inp, out, n, base) : $ex)
    end
    return ex
end

# Décode n valeurs de w bits, compactées à partir du mot inp, et leur ajoute base ; écrit des groupes entiers de 64.
@inline function unpack_bits(inp::Ptr{UInt64}, w::Int, n::Int, base::UInt32, out::Ptr{Int32})
    if w == 0
        v = base % Int32
        for i in 0:n-1
            put!(out, i, v)
        end
        return nothing
    end
    unpack_dispatch(w, inp, out, n, base)
    return nothing
end

# Les mêmes valeurs aux positions pos (rangs à partir du mot inp), dans l'ordre : out[i] est celle de pos[i].
@inline function sel_bits(inp::Ptr{UInt64}, w::Int, base::UInt32, pos::Ptr{Int32}, n::Int, out::Ptr{Int32})
    if w == 0
        for i in 0:n-1
            put!(out, i, base % Int32)
        end
        return nothing
    end
    mask = (UInt64(1) << w) - UInt64(1)
    for i in 0:n-1
        bit = Int(at(pos, i)) * w
        idx = bit >> 6
        sh = bit & 63
        v = (at(inp, idx) >> sh) | ((at(inp, idx + 1) << 1) << (63 - sh))
        put!(out, i, (((v & mask) % UInt32) + base) % Int32)
    end
    return nothing
end

# Deltas : out porte les écarts d'un vecteur de n lignes ; il reçoit ses valeurs, la première étant celle du jalon.
@inline function prefix_sum(out::Ptr{Int32}, n::Int, first::Int32)
    v = first
    put!(out, 0, first)
    for i in 1:n-1
        v += at(out, i)
        put!(out, i, v)
    end
    return nothing
end

# ------------------------------------------------------------------------------------------------ VK
# Produit scalaire de deux vecteurs de VK, en simple précision ; il ne sert qu'aux normes. @simd donne au compilateur
# le droit de réordonner les additions : il choisit lui-même ses accumulateurs (seize accumulateurs écrits, qu'il n'a
# pas le droit de réordonner, donnent 1,7 s à un fil contre 0,7) ; muladd lui permet de fusionner la multiplication
# et l'addition. Toute somme partielle est un entier exact : l'ordre ne change pas le résultat.
@inline function dot(a::Ptr{Float32}, b::Ptr{Float32})
    s = 0.0f0
    @simd for k in 0:VK_DIM-1
        s = muladd(at(a, k), at(b, k), s)
    end
    return s
end

# Tranche transposée (SPEC, 4.9) : t porte les VK_TILE vecteurs d'une tranche composante par composante
# (t[k * VK_TILE + j] = composante k du vecteur j), une tranche incomplète complétée par des zéros. La copie va rangée
# par rangée.
const VK_FRONT = 2  # requêtes menées de front devant une tranche
function vk_transpose(v::Ptr{Float32}, n::Int, t::Ptr{Float32})
    for k in 0:VK_DIM-1, j in 0:VK_TILE-1
        put!(t, k * VK_TILE + j, j < n ? at(v, j * VK_DIM + k) : 0.0f0)
    end
    return nothing
end

# Distances d'une requête, puis de deux menées de front, aux VK_TILE vecteurs de la tranche : la composante k de la
# requête multiplie la rangée k, et VK_TILE accumulateurs portent les produits scalaires, sans voies ni réduction ni
# réordonnancement. À deux requêtes, chaque rangée, lue une fois, sert les deux. Le langage n'a pas de quoi dire que
# deux pointeurs ne se recouvrent pas : les accumulateurs sont un n-uplet, valeur immuable refaite à chaque rangée,
# que le compilateur garde dans des registres ; les distances en sont un autre, écrit d'un coup.
const Row = NTuple{VK_TILE,Float32}
@inline vk_row(a::Row, x::Float32, r::Ptr{Float32}) = ntuple(j -> muladd(x, at(r, j - 1), a[j]), Val(VK_TILE))
@inline vk_dist(a::Row, n::Float32, norm::Ptr{Float32}) = ntuple(j -> n + at(norm, j - 1) - 2.0f0 * a[j], Val(VK_TILE))
function vk_one(t::Ptr{Float32}, q::Ptr{Float32}, norm::Ptr{Float32}, qn::Ptr{Float32}, dist::Ptr{Float32})
    a = ntuple(_ -> 0.0f0, Val(VK_TILE))
    for k in 0:VK_DIM-1
        a = vk_row(a, at(q, k), t + 4 * VK_TILE * k)
    end
    unsafe_store!(Ptr{Row}(dist), vk_dist(a, at(qn, 0), norm))
    return nothing
end
function vk_front(t::Ptr{Float32}, q::Ptr{Float32}, norm::Ptr{Float32}, qn::Ptr{Float32}, dist::Ptr{Float32})
    a = b = ntuple(_ -> 0.0f0, Val(VK_TILE))
    for k in 0:VK_DIM-1
        r = t + 4 * VK_TILE * k
        a = vk_row(a, at(q, k), r)
        b = vk_row(b, at(q, VK_DIM + k), r)
    end
    da, db = vk_dist(a, at(qn, 0), norm), vk_dist(b, at(qn, 1), norm)
    unsafe_store!(Ptr{Row}(dist), da)
    unsafe_store!(Ptr{Row}(dist + 4 * VK_TILE), db)
    return nothing
end

# Nombre de distances de la tranche qui ne dépassent pas w.
@inline function vk_reach(dist::Ptr{Float32}, w::Float32)
    c = 0
    for j in 0:VK_TILE-1
        c += at(dist, j) <= w
    end
    return c
end

# ------------------------------------------------------------------------------------------------ sélection, T1
# Positions (base + i) des valeurs v[i] comprises entre lo et hi, bornes comprises ; sans branchement.
@inline function sel_between(v::Ptr{Int32}, n::Int, lo::Int32, hi::Int32, base::Int, pos::Ptr{Int32})
    k = 0
    for i in 0:n-1
        x = at(v, i)
        put!(pos, k, (base + i) % Int32)
        k += (x >= lo) & (x <= hi)
    end
    return k
end

# Parmi n entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi.
@inline function keep_between(v::Ptr{Int32}, pos_in::Ptr{Int32}, pay_in::Ptr{Int32}, n::Int, lo::Int32, hi::Int32,
                              pos_out::Ptr{Int32}, pay_out::Ptr{Int32})
    k = 0
    for i in 0:n-1
        x = at(v, i)
        put!(pos_out, k, at(pos_in, i))
        put!(pay_out, k, at(pay_in, i))
        k += (x >= lo) & (x <= hi)
    end
    return k
end

# Agrégation de T1 : un vecteur de n lignes dans le tableau des six groupes (8 mots par groupe : quantité, prix, prix
# remisé, prix taxé, remise, compte) ; ship non nul : seules comptent les lignes dont la date ne dépasse pas cut.
# La fonction n'est pas intégrée à la tâche (barrière de fonction) : sa boucle garde ainsi ses pointeurs en registres.
@inline function t1_add!(agg::Ptr{Int64}, grp, qty, ext, disc, dp, ch, i)
    g = agg + 64 * Int(at(grp, i))
    put!(g, 0, at(g, 0) + at(qty, i))
    put!(g, 1, at(g, 1) + at(ext, i))
    put!(g, 2, at(g, 2) + at(dp, i))
    put!(g, 3, at(g, 3) + at(ch, i))
    put!(g, 4, at(g, 4) + at(disc, i))
    put!(g, 5, at(g, 5) + 1)
end

@noinline function t1_aggregate(agg::Ptr{Int64}, grp::Ptr{Int32}, qty::Ptr{Int32}, ext::Ptr{Int32}, disc::Ptr{Int32},
                              dp::Ptr{Int64}, ch::Ptr{Int64}, ship::Ptr{Int32}, cut::Int32, n::Int, sel::Ptr{Int32})
    if ship == C_NULL
        for i in 0:n-1
            t1_add!(agg, grp, qty, ext, disc, dp, ch, i)
        end
    else
        k = sel_between(ship, n, typemin(Int32), cut, 0, sel)
        for j in 0:k-1
            t1_add!(agg, grp, qty, ext, disc, dp, ch, Int(at(sel, j)))
        end
    end
    return nothing
end

# ------------------------------------------------------------------------------------------------ partitions
# Tampons d'un fil : pour chaque partition, une liste de morceaux pris dans son arène. Un morceau : 64 octets
# d'en-tête (adresse du suivant, puis octets utilisés sur 32 bits), suivis de CHUNK octets de tuples.
mutable struct Parts
    cur::Vector{Ptr{UInt8}}
    lim::Vector{Ptr{UInt8}}
    head::Vector{Ptr{UInt8}}
    tail::Vector{Ptr{UInt8}}
    tsize::Int
    arena::Arena
    Parts() = new(fill(Ptr{UInt8}(0), NPART), fill(Ptr{UInt8}(0), NPART), fill(Ptr{UInt8}(0), NPART),
                  fill(Ptr{UInt8}(0), NPART), 0)
end

function parts_init!(p::Parts, a::Arena, tsize::Int)
    fill!(p.cur, C_NULL)
    fill!(p.lim, C_NULL)
    fill!(p.head, C_NULL)
    fill!(p.tail, C_NULL)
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
        p.lim[k] = c + 64 + (CHUNK ÷ p.tsize) * p.tsize
        return p.cur[k]
    end
end

# Adresse du prochain tuple de la partition k (comptée à partir de zéro).
@inline function parts_push!(p::Parts, k0::Int)
    k = k0 + 1
    @inbounds begin
        t = p.cur[k]
        if t == p.lim[k]
            t = parts_chunk!(p, k)
        end
        p.cur[k] = t + p.tsize
        return t
    end
end

function parts_close!(p::Parts)
    @inbounds for k in 1:NPART
        tail = p.tail[k]
        tail != C_NULL && unsafe_store!(Ptr{UInt32}(tail + 8), (p.cur[k] - (tail + 64)) % UInt32)
    end
    return nothing
end
