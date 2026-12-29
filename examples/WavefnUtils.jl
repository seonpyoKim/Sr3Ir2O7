struct Wavefn2D
    Ψ::Vector{ComplexF64}
    k_grid_vec::Vector{Momentum2D}
end

function construct_wavefn(Ψ::Vector{ComplexF64}, k_grid_vec::Vector{Momentum2D})
    Wavefn2D(Ψ, k_grid_vec)
end

function scatter_wavefn_2d_real(wf::Wavefn2D; kwargs...)
    k_grid_vec = wf.k_grid_vec
    Ψ = wf.Ψ

    extract_kx = (x::Momentum2D -> x.k[1])
    extract_ky = (x::Momentum2D -> x.k[2])

    kx = extract_kx.(k_grid_vec)
    ky = extract_ky.(k_grid_vec)

    display(scatter(
        kx, 
        ky, 
        real.(Ψ);
        kwargs...
    ))
end

function heatmap_wavefn_2d_real(wf::Wavefn2D; gridsize, kwargs...)
    Ψ = regular_grid_vector_to_matrix(wf.Ψ;gridsize)
    k = [2π*i/gridsize-π for i in 1:gridsize]

    display(heatmap(
        k,
        k, 
        real.(Ψ);
        c=cgrad([:blue, :white, :red]),
        kwargs...
    ))
end