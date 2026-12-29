import Base

struct Momentum2D
    k::Tuple{Float64, Float64}
end

Base.:+(x::Momentum2D, y::Momentum2D) = Momentum2D((x.k[1]+y.k[1], x.k[2]+y.k[2]))
Base.:-(x::Momentum2D, y::Momentum2D) = Momentum2D((x.k[1]-y.k[1], x.k[2]-y.k[2]))
Base.:-(x::Momentum2D) = Momentum2D((-x.k[1], -x.k[2]))
Base.:(==)(x::Momentum2D, y::Momentum2D) = (x.k[1] == y.k[1] && x.k[2] == y.k[2])
Base.:/(x::Momentum2D, y::Number) = Momentum2D((x.k[1]/y, x.k[2]/y))

function regular_grid_vector_to_matrix(grid_vec::Vector{T}; gridsize)::Matrix{T} where T
    result = Array{T}(undef, gridsize, gridsize)
    for x in 1:gridsize
        for y in 1:gridsize
            idx_1d = gridsize*(x-1) + y
            result[x, y] = grid_vec[idx_1d]
        end
    end
    result
end

function square_BZ_regular_vector(;gridsize)::Vector{Momentum2D}
    result = Array{Momentum2D}(undef, gridsize^2)
    for kx in 1:gridsize
        for ky in 1:gridsize
            kidx = gridsize*(kx-1) + ky
            result[kidx] = Momentum2D((2π*kx/gridsize-π, 2π*ky/gridsize-π))
        end
    end
    result
end


function square_BZ_regular_matrix(;gridsize)::Matrix{Momentum2D}
    result = Array{Momentum2D}(undef, gridsize, gridsize)
    for kx in 1:gridsize
        for ky in 1:gridsize
            result[kx, ky] = Momentum2D((2π*kx/gridsize-π, 2π*ky/gridsize-π))
        end
    end
    result
end