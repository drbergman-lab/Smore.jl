```@meta
CurrentModule = Smore
```

# Smore.jl

Smore.jl loads SmoreBase.jl, SmoreFit.jl and SmoreGSA.jl with one `using Smore`: every step from complex model (CM) output to accepted CM parameter sets.

!!! tierbrief
    A surrogate model (SM) is a small, fast model fitted to the output of a slow CM. The three packages fit the SM, measure how well its parameters are determined, and use that to say which CM parameter sets agree with data and which CM parameters matter. Smore.jl re-exports the three packages, so every function and type it brings comes from one of them.

!!! tierfull
    A CM, such as an agent-based model, is too slow to run at the many CM parameter sets that calibration or sensitivity analysis needs. The Smore approach runs the CM at a modest number of CM parameter sets, fits an SM with a few parameters to the CM output at each one, and records how well those SM parameters are determined, as a confidence interval (CI) per SM parameter. The rest of the work happens in the space of SM parameters. Real-world data are fitted with the same SM, and a CM parameter set is accepted when its CIs agree with the data's CIs. The same CIs, interpolated between CM parameter sets, let the SM stand in for the CM in a global sensitivity analysis.

    Each step lives in its own package so that it can be installed and versioned alone. Smore.jl is the package to install when you want all of them.

## Where it sits in the pipeline

| Stage | Package | Main names |
|:---|:---|:---|
| CM output and data | SmoreBase.jl | `CMData`, `GridCMSample` |
| Fit the SM | SmoreBase.jl | `ODESurrogateModel`, `CustomSurrogateModel`, `ParameterPrior`, `SMFitProblem`, `fitSurrogate` |
| Profile the SM parameters | SmoreBase.jl | `quantifyUncertainty`, `ProfileLikelihood` |
| Posterior on CM parameters | SmoreFit.jl | `buildPosterior`, `posteriorSamples`, `acceptedGrid` |
| Sensitivity | SmoreGSA.jl | `runSensitivity`, `EFAST`, `Morris` |

!!! tierbrief
    CM output and data → fit the SM (SmoreBase.jl) → profile the SM parameters (SmoreBase.jl) → posterior on CM parameters (SmoreFit.jl) or sensitivity (SmoreGSA.jl). The last two stages are alternatives that start from the same profiles.

## Installation

Smore.jl requires Julia 1.10.10 or later. It is registered in the [BergmanLabRegistry](https://github.com/drbergman-lab/BergmanLabRegistry), which you add once per Julia installation. In the Julia REPL, press `]` to reach the `pkg>` prompt, then run the lines below. The first line is needed only on a new Julia installation, which does not yet have Julia's General registry.

```
pkg> registry add General
pkg> registry add https://github.com/drbergman-lab/BergmanLabRegistry
pkg> add Smore
```

`add Smore` installs [SmoreBase.jl](https://github.com/drbergman-lab/SmoreBase.jl), [SmoreFit.jl](https://github.com/drbergman-lab/SmoreFit.jl) and [SmoreGSA.jl](https://github.com/drbergman-lab/SmoreGSA.jl) with it. Optional packages, added the same way:

- `OrdinaryDiffEq` — needed for `ODESurrogateModel`.
- `PhysiCellModelManager` — needed to read PhysiCell output directly.
- `Plots` — activates the plot recipes for SmoreBase.jl and SmoreGSA.jl results.

## First example

Fit a logistic growth SM to the output of one CM run and get a CI for each SM parameter.

!!! tierbrief
    `CMData` holds the mean and SD of the CM output over time. `fitSurrogate` returns the best-fit SM parameters, and `quantifyUncertainty` returns a profile with a CI for each of them. `ODESurrogateModel` needs `using OrdinaryDiffEq`.

!!! tierfull
    The CM output here is synthetic: a logistic curve with growth rate 0.6 and carrying capacity 4, with an SD of 0.2 at every time. In real use the mean and SD come from replicate runs of the CM at one CM parameter set.

    The SM is the logistic growth equation `du = r·u·(1 − u/K)` with SM parameters `r` and `K`. `ParameterPrior` gives the prior range of each: the fit stays inside it, and the profile covers it. The second argument of `fitSurrogate` is the starting value of `r` and `K`. The last argument of `quantifyUncertainty`, `1`, asks for the profile of the first (here the only) CM parameter set.

    The fitted values come back as one row per CM parameter set and one column per SM parameter. Each CI end is a number when the profile crosses its threshold inside the prior range (a bounded side) and `nothing` when it does not (an open side).

```@example first
using Smore
using OrdinaryDiffEq   # needed for ODESurrogateModel

# CM output: mean and SD of one output variable over time (synthetic here)
times   = collect(0.0:2.0:20.0)
cm_mean = [4.0 / (1 + (4.0 / 0.01 - 1) * exp(-0.6 * t)) for t in times]
cm_sd   = fill(0.2, length(times))
data    = CMData(mean = cm_mean, sd = cm_sd, times = times)

# SM: logistic growth, du = r*u*(1 - u/K), with SM parameters r and K
sm = ODESurrogateModel(
    ode_fn = (du, u, p, t) -> (du[1] = p[1] * u[1] * (1 - u[1] / p[2])),
    y0     = [0.01],
    solver = Tsit5(),
)
prior   = ParameterPrior([0.05, 0.5], [2.0, 10.0]; names = ["r", "K"])
problem = SMFitProblem(sm, data, prior)   # loss defaults to GaussianNLL()

fit = fitSurrogate(problem, [0.5, 5.0])   # starting values of r and K
fit.parameters
```

```@example first
uq = quantifyUncertainty(ProfileLikelihood(), problem, fit, 1)
[(pc.parameter_name, pc.ci_lower, pc.ci_upper) for pc in uq.profiles]
```

## Where next

- [The three packages](man/packages.md): what each package does and how they connect.
- [End-to-end pipeline](man/pipeline.md): one example from CM output on a grid of CM parameter sets to the accepted CM parameter sets, with a sensitivity analysis from the same profiles.
- [API reference](api.md): every name that `using Smore` brings into scope, by package.

## Related packages

| Package | What it holds | Documentation |
|:---|:---|:---|
| SmoreBase.jl | Data containers, SMs, fitting, profiles, sampling | <https://drbergman-lab.github.io/SmoreBase.jl/stable/> |
| SmoreFit.jl | Posterior on CM parameters | <https://drbergman-lab.github.io/SmoreFit.jl/stable/> |
| SmoreGSA.jl | Global sensitivity analysis | <https://drbergman-lab.github.io/SmoreGSA.jl/stable/> |
| SmoreExamples.jl | Runnable Pluto notebooks | <https://drbergman-lab.github.io/SmoreExamples.jl/stable/> |
