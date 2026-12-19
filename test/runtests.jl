using Smore
using Test

@testset "Smore" begin
    @test Smore isa Module
    @test isdefined(Smore, :SmoreBase)
    @test isdefined(Smore, :SmoreFit)
    @test isdefined(Smore, :SmoreGSA)

    # Every name that SmoreBase, SmoreFit or SmoreGSA exports is exported by Smore too, and
    # is the same object as in its own package.
    exported = Set(names(Smore))
    @testset "re-exports $(nameof(pkg))" for pkg in (SmoreBase, SmoreFit, SmoreGSA)
        for name in names(pkg)
            name === nameof(pkg) && continue
            @test name in exported
            @test isdefined(Smore, name) && getfield(Smore, name) === getfield(pkg, name)
        end
    end
end
