# Smore.jl

[![Stable](https://img.shields.io/badge/docs-stable-blue.svg)](https://drbergman-lab.github.io/Smore.jl/stable/)
[![Dev](https://img.shields.io/badge/docs-dev-blue.svg)](https://drbergman-lab.github.io/Smore.jl/dev/)
[![Build Status](https://github.com/drbergman-lab/Smore.jl/actions/workflows/CI.yml/badge.svg?branch=main)](https://github.com/drbergman-lab/Smore.jl/actions/workflows/CI.yml?query=branch%3Amain)
[![Coverage](https://codecov.io/gh/drbergman-lab/Smore.jl/branch/main/graph/badge.svg)](https://codecov.io/gh/drbergman-lab/Smore.jl)

Smore.jl loads the three packages of the Smore pipeline with one `using Smore`. A surrogate model (SM) is a small, fast model fitted to the output of a slow complex model (CM), such as an agent-based model. The packages fit the SM to CM output, measure how well its parameters are determined, and use that to find the CM parameter sets that agree with real-world data and the CM parameters that the output is sensitive to.

Smore.jl is a Julia port and generalization of [SMoReParS](https://github.com/drbergman/SMoReParS) (MATLAB).

The pipeline: CM output and data → fit the SM (SmoreBase.jl) → profile the SM parameters (SmoreBase.jl) → posterior on CM parameters (SmoreFit.jl) or sensitivity (SmoreGSA.jl).

| Package | What it does | Documentation |
|---------|--------------|---------------|
| [SmoreBase.jl](https://github.com/drbergman-lab/SmoreBase.jl) | Holds CM output, fits the SM, computes a confidence interval (CI) for each SM parameter | [docs](https://drbergman-lab.github.io/SmoreBase.jl/stable/) |
| [SmoreFit.jl](https://github.com/drbergman-lab/SmoreFit.jl) | Finds the CM parameter sets that agree with real-world data | [docs](https://drbergman-lab.github.io/SmoreFit.jl/stable/) |
| [SmoreGSA.jl](https://github.com/drbergman-lab/SmoreGSA.jl) | Global sensitivity analysis of the CM output with respect to the CM parameters | [docs](https://drbergman-lab.github.io/SmoreGSA.jl/stable/) |

Smore.jl defines no functions of its own. Each of the three packages is registered and can be installed alone.

## Installation

Smore.jl requires Julia 1.10.10 or later. It is registered in the [BergmanLabRegistry](https://github.com/drbergman-lab/BergmanLabRegistry), which you add once per Julia installation. In the Julia REPL, press `]` to reach the `pkg>` prompt, then run the lines below. The first line is needed only on a new Julia installation, which does not yet have Julia's General registry.

```
pkg> registry add General
pkg> registry add https://github.com/drbergman-lab/BergmanLabRegistry
pkg> add Smore
```

`add Smore` installs SmoreBase.jl, SmoreFit.jl and SmoreGSA.jl with it. Optional packages, added the same way:

- `OrdinaryDiffEq` — needed for `ODESurrogateModel`, as in the Quick Start below.
- `PhysiCellModelManager` — needed to read PhysiCell output directly.
- `Plots` — activates the plot recipes for SmoreBase.jl and SmoreGSA.jl results.

## Quick Start

Fit a logistic growth SM to the output of one CM run and get a CI for each SM parameter. This runs as written once `Smore` and `OrdinaryDiffEq` are installed.

```julia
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
fit.parameters                            # 1×2 matrix, close to [0.6 4.0]

uq = quantifyUncertainty(ProfileLikelihood(), problem, fit, 1)
[(pc.parameter_name, pc.ci_lower, pc.ci_upper) for pc in uq.profiles]
```

With only `Smore` added to the environment, the line that loads the packages is `using Smore`; `using SmoreBase` works only where SmoreBase was added by name.

The [end-to-end pipeline](https://drbergman-lab.github.io/Smore.jl/stable/man/pipeline/) page continues from here: CM output on a grid of CM parameter sets, the posterior on CM parameters with `buildPosterior`, and a sensitivity analysis with `runSensitivity`.

## Documentation

- [Smore.jl documentation](https://drbergman-lab.github.io/Smore.jl/stable/): [the three packages](https://drbergman-lab.github.io/Smore.jl/stable/man/packages/), the [end-to-end pipeline](https://drbergman-lab.github.io/Smore.jl/stable/man/pipeline/), and the [list of every name](https://drbergman-lab.github.io/Smore.jl/stable/api/) that `using Smore` brings.
- The guide for each function is in the documentation of the package that defines it, linked in the table above.
- [`AGENTS.md`](AGENTS.md) has the commands to test the package and build the documentation.

## Related packages

- [SmoreBase.jl](https://github.com/drbergman-lab/SmoreBase.jl)
- [SmoreFit.jl](https://github.com/drbergman-lab/SmoreFit.jl)
- [SmoreGSA.jl](https://github.com/drbergman-lab/SmoreGSA.jl)
- [SmoreExamples.jl](https://github.com/drbergman-lab/SmoreExamples.jl): Pluto notebooks that work through the pipeline with plots.

---

## Implementation Status

Each sub-package tracks its own implementation status — see their READMEs, linked below. This
repo has no pipeline features of its own beyond the meta-package re-export (see PRD.md); keeping
a duplicated checklist here went stale twice already (an already-shipped `SmoreFit` feature
listed as not-yet-built, and a `SmoreGSA` item filed under the wrong heading), so it isn't
maintained here anymore.

| Sub-package | Implementation Status |
|---|---|
| `SmoreBase` | [SmoreBase.jl README](https://github.com/drbergman-lab/SmoreBase.jl/blob/main/README.md#implementation-status) |
| `SmoreFit`  | [SmoreFit.jl README](https://github.com/drbergman-lab/SmoreFit.jl/blob/main/README.md#implementation-status) |
| `SmoreGSA`  | [SmoreGSA.jl README](https://github.com/drbergman-lab/SmoreGSA.jl/blob/main/README.md#implementation-status) |
