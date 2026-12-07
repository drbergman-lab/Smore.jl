```@meta
CurrentModule = Smore
```

# Smore

Documentation for [Smore](https://github.com/drbergman-lab/Smore.jl).

## Installation

Smore requires Julia 1.10.10 or later. It is registered in the [BergmanLabRegistry](https://github.com/drbergman-lab/BergmanLabRegistry), which you add once per Julia installation together with Julia's General registry (Julia adds General by itself only when no other registry is installed). In the Julia REPL, press `]` to enter the package manager, then run:

```
pkg> registry add General
pkg> registry add https://github.com/drbergman-lab/BergmanLabRegistry
pkg> add Smore
```

`add Smore` installs [SmoreBase.jl](https://github.com/drbergman-lab/SmoreBase.jl), [SmoreFit.jl](https://github.com/drbergman-lab/SmoreFit.jl) and [SmoreGSA.jl](https://github.com/drbergman-lab/SmoreGSA.jl) with it. Optional packages, added the same way:

- `OrdinaryDiffEq` — needed for `ODESurrogateModel`.
- `PhysiCellModelManager` — needed to read PhysiCell output directly.
- `Plots` — activates the plot recipes for SmoreBase and SmoreGSA results.

## Pipeline Overview

| Step | Sub-package | API |
|------|-------------|-----|
| 1–4  | `SmoreBase` | `SMFitProblem`, `fitSurrogate` |
| 5    | `SmoreBase` | `quantifyUncertainty` (profile likelihood) |
| 6    | `SmoreBase` | `sampleSMPredictions` |
| 7    | `SmoreGSA`  | `runSensitivity` |
| 8    | `SmoreFit`  | `buildPosterior`, `posteriorScore`, `inPosterior` |

Steps 1–6 fit a surrogate model (SM) to complex model (CM) output and quantify its parameter
uncertainty. The shared backbone from there is a per-CM-parameter-set `ProfileLikelihoodResult`:

- **Step 7 (`SmoreGSA`)** treats those profiles as an uncertainty envelope and asks how SM output
  varies as CM parameters change.
- **Step 8 (`SmoreFit`)** treats those profiles as one side of a comparison and asks which CM
  parameter values are consistent with real-world data.

Same upstream cost, two complementary downstream answers. See
[SmoreExamples.jl](https://github.com/drbergman-lab/SmoreExamples.jl) for a full walkthrough —
`logistic_growth_pipeline.jl` for Steps 1–7, `cm_posterior_pipeline.jl` for Step 8.

```@index
```

```@autodocs
Modules = [Smore]
```
