"""
    Smore

Load the three packages of the Smore pipeline with one line: `using Smore` has the effect of
`using SmoreBase, SmoreFit, SmoreGSA`.

Every function and type that `using Smore` brings comes from one of these packages.
Smore.jl re-exports every name each of them exports:

- SmoreBase.jl: the objects a fit is built from (`CMData`, `ODESurrogateModel`,
  `CustomSurrogateModel`, `ParameterPrior`, `SMFitProblem`), `fitSurrogate`,
  `quantifyUncertainty` and the sampling functions;
- SmoreFit.jl: `buildPosterior` and the functions that read its result;
- SmoreGSA.jl: `runSensitivity` with the `EFAST` and `Morris` methods.

The three modules are exported too, so a name that is not exported can be reached as
`SmoreBase.name`, `SmoreFit.name` or `SmoreGSA.name` after `using Smore`.

The docstring of a re-exported name is the one written in its own package, so `?fitSurrogate`
works after `using Smore`.

# Examples

```jldoctest
julia> using Smore

julia> fitSurrogate === SmoreBase.fitSurrogate
true

julia> buildPosterior === SmoreFit.buildPosterior
true

julia> runSensitivity === SmoreGSA.runSensitivity
true
```
"""
module Smore

using Reexport

@reexport using SmoreBase
@reexport using SmoreFit
@reexport using SmoreGSA

end
