using LinearAlgebra
using MKL

struct ModelParams
    t::Float64
    J::Float64
    m::Float64
    U::Float64
    ModelParams(t::Float64, U::Float64, m::Float64) = new(t, 4*t^2/U, m, U)
end

struct FittingParams
    t1::Float64
    t2::Float64
    min::Float64
end

function γ(q::Momentum2D)::Float64
    (qx, qy) = q.k
    1/2*(cos(qx) + cos(qy))
end

# Solve u, v numerically which gives the Bogoliubov transformation
# Assume that all u, v are real

function uv(q::Momentum2D)::Vector{Float64}
    γq = γ(q)
    # remove singularity
    if abs(γq) == 1
        [0, 0]
    else
        θ = atanh(-γq)/2
        u1 = cosh(θ)
        v1 = sinh(θ)
        bogol_mat = [u1 v1; v1 u1]
        uv_coeff_mat = inv(bogol_mat)
        [uv_coeff_mat[1], uv_coeff_mat[2]]
    end
end

function u(q::Momentum2D)::Float64
    γq = γ(q)
    if γq^2 == 1
        0
    else
        sqrt(1/2 * (1 + 1/sqrt(1 - γq^2)))
    end
end

function v(q::Momentum2D)::Float64
    γq = γ(q)
    if γq^2 == 1
        0
    else
        sign(γq)*sqrt(1/2 * (1/sqrt(1 - γq^2) - 1))
    end
end

function ω(q::Momentum2D; params::ModelParams)::Float64
    m = params.m
    J = params.J
    (1 + 2*m)*J*sqrt(1 - γ(q)^2)
end

function M(k::Momentum2D, q::Momentum2D)::Float64
    4*(γ(k)*u(q) - γ(k+q)*v(q))
end

function ϵk_analytic(k::Momentum2D; params::FittingParams)::Float64
    (kx, ky) = k.k
    (t1, t2, min) = (params.t1, params.t2, params.min)
    -2*t1*(cos(kx + ky) + cos(kx - ky))-2*t2*(cos(2*kx) + cos(2*ky) + 2) + min
end

function e_to_idx(e, e_incr, e_min)
    if e < e_min
        1
    else
        round(Int, (e - e_min) / e_incr) + 1
    end
end

function idx_to_e(i, e_incr, e_min)
    e_min + e_incr*(i-1)
end

function Σ_init_part(k::Momentum2D, BZ_grid_vec::Vector{Momentum2D}, smallϵ::Float64; params::ModelParams)::Float64
    result = 0
    for q in BZ_grid_vec
        result += (M(k-q, q))^2 / (smallϵ - ω(q; params))
    end
    result
end

function initializeΣcollection(BZ_grid_vec::Vector{Momentum2D}, smallϵ::Float64; gridsize, e_min, e_incr, params::ModelParams)::Matrix{ComplexF64}
    e_size = floor(Int, (abs(e_min) / e_incr)) * 2
    Σcollection = Array{ComplexF64}(undef, gridsize^2, e_size)
    broadcast_fn = (x -> Σ_init_part(x, BZ_grid_vec, smallϵ; params))
    init_Σ = broadcast_fn.(BZ_grid_vec)
    (m, t) = (params.m, params.t)
    Σcollection[:, 1] = (1+2*m)*t^2/(2*gridsize^2) * init_Σ
    Σcollection
end

function updateΣcollectionThreaded(Σcollection::Matrix{ComplexF64}, BZ_grid_vec::Vector{Momentum2D}; e_incr::Float64, e_min::Float64, params::ModelParams)
    (matsize, e_size) = size(Σcollection)
    (m, J, t) = (params.m, params.J, params.t)
    η = 0.1*im*(1+2*m)*J
    for e_idx in 2:e_size
        e = idx_to_e(e_idx, e_incr, e_min)
        Threads.@threads for i in 1:length(BZ_grid_vec)
            k = BZ_grid_vec[i]
            result = 0
            for j in 1:length(BZ_grid_vec)
                p = BZ_grid_vec[j]
                additional = Σcollection[j, e_to_idx(e - ω(k-p; params), e_incr, e_min)]
                result += (M(p, k-p))^2 / (e + η - ω(k-p; params) - additional)
            end
            Σcollection[i, e_idx] = (1+2*m)*t^2/(2*matsize)*result
        end
    end
end

function updateΣcollection(Σcollection::Matrix{ComplexF64}, BZ_grid_vec::Vector{Momentum2D}; e_incr::Float64, e_min::Float64, params::ModelParams)
    (matsize, e_size) = size(Σcollection)
    (m, J, t) = (params.m, params.J, params.t)
    η = 0.1*im*(1+2*m)*J
    for e_idx in 2:e_size
        e = idx_to_e(e_idx, e_incr, e_min)
        for i in 1:length(BZ_grid_vec)
            k = BZ_grid_vec[i]
            result = 0
            for j in 1:length(BZ_grid_vec)
                p = BZ_grid_vec[j]
                additional = Σcollection[j, e_to_idx(e - ω(k-p; params), e_incr, e_min)]
                result += (M(p, k-p))^2 / (e + η - ω(k-p; params) - additional)
            end
            Σcollection[i, e_idx] = (1+2*m)*t^2/(2*matsize)*result
        end
    end
end

function find_ϵk(Σcollection::Matrix{ComplexF64}; e_incr, e_min, tol::Float64, gridsize)::Matrix{Float64}
    (matsize, e_size) = size(Σcollection)
    ek = Array{Float64}(undef, gridsize^2)
    e_window = [e_min + (i-1)*e_incr for i in 1:e_size]
    for i in 1:matsize
        dispersion_candidate = real.(Σcollection[i, :])
        candidate_energies = dispersion_candidate[findall(x -> abs(x) < tol, e_window - dispersion_candidate)]
        ek[i] = minimum(candidate_energies)
    end
    regular_grid_vector_to_matrix(ek; gridsize)
end

function find_dispersion_parameters(ϵk::Matrix{Float64}, BZ_grid_mat::Matrix{Momentum2D}; params::ModelParams, gridsize)
    t = params.t
    ϵk_min = minimum(ϵk)

    t1_range = [-0.1*t + 0.001*i*t for i in 1:80]
    t2_range = [-0.1*t + 0.001*i*t for i in 1:80]

    result_t1 = 0
    result_t2 = 0
    error = Inf

    for t1 in t1_range
        for t2 in t2_range
            approximated_form = Array{Float64}(undef, gridsize, gridsize)
            for i in 1:gridsize
                for j in 1:gridsize
                    k = BZ_grid_mat[i, j]
                    approximated_form[i, j] = ϵk_analytic(k; params=FittingParams(t1, t2, ϵk_min))
                end
            end
            iter_error = sum((approximated_form - ϵk).^2)
            if iter_error < error
                error = iter_error
                result_t1 = t1
                result_t2 = t2
            end
        end
    end
    (result_t1, result_t2, ϵk_min)
end

function largeJ_ϵk(k::Momentum2D, BZ_grid_vec::Vector{Momentum2D}; params::ModelParams)::Float64
    result = 0
    (m, t) = (params.m, params.t)
    for q in BZ_grid_vec
        ωq = ω(q; params)
        if ωq == 0
            continue
        else
            result += (M(k-q, q))^2 / ω(q; params)
        end
    end
    -(1+2*m)*t^2/(2*length(BZ_grid_vec)) * result
end

function largeJ_ϵk(BZ_grid_vec::Vector{Momentum2D}; gridsize, params::ModelParams)::Matrix{Float64}
    apply_fn = (x -> largeJ_ϵk(x, BZ_grid_vec; params))
    result = apply_fn.(BZ_grid_vec)
    regular_grid_vector_to_matrix(result; gridsize)
end

function intermediate_H(K::Momentum2D, BZ_grid_vec::Vector{Momentum2D}, Eb::Float64; gridsize, fitting_params::FittingParams, model_params::ModelParams)::Matrix{Float64}
    matsize = gridsize^2
    result = Array{Float64}(undef, matsize, matsize)
    (m, t, U) = (model_params.m, model_params.t, model_params.U)
    for i in 1:matsize
        for j in 1:matsize
            k = BZ_grid_vec[i]
            p = BZ_grid_vec[j]
            result[i, j] = M(K/2+p,k-p)*M(K/2-k,k-p)/(Eb-U-ϵk_analytic(K/2+p;params=fitting_params)-ω(k-p;params=model_params)-ϵk_analytic(K/2-k;params=fitting_params)) + M(K/2+k,-k+p)*M(K/2-p,-k+p)/(Eb-U-ϵk_analytic(K/2+k;params=fitting_params)-ω(k-p;params=model_params)-ϵk_analytic(K/2-p;params=fitting_params))
        end
    end
    result * -(1 + 2*m)*t^2/(2*matsize)
end

function effective_H(K::Momentum2D, BZ_grid_vec::Vector{Momentum2D}, Eb::Float64; gridsize, fitting_params::FittingParams, model_params::ModelParams)::Matrix{Float64}
    im_H = intermediate_H(K, BZ_grid_vec, Eb; gridsize, fitting_params, model_params)
    for i in 1:length(BZ_grid_vec)
        k = BZ_grid_vec[i]
        λk = Eb - model_params.U - ϵk_analytic(K/2+k;params=fitting_params) - ϵk_analytic(K/2-k;params=fitting_params)
        im_H[i, :] = im_H[i, :] ./ λk
    end
    im_H
end