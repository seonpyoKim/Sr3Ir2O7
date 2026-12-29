using Test
using Sr3Ir2O7

@testset "Sr3Ir2O7 패키지 로딩" begin
    @test samefile(pathof(Sr3Ir2O7), joinpath(@__DIR__, "..", "src", "Sr3Ir2O7.jl"))
end
