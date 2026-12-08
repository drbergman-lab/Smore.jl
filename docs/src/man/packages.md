# The three packages

`using Smore` loads SmoreBase.jl, SmoreFit.jl and SmoreGSA.jl; this page says what each one does, which page of its documentation covers each task, and which objects pass from one package to the next.

!!! tierbrief
    The pipeline is: complex model (CM) output and data → fit the surrogate model (SM) (SmoreBase.jl) → profile the SM parameters (SmoreBase.jl) → posterior on CM parameters (SmoreFit.jl) or sensitivity (SmoreGSA.jl). SmoreFit.jl and SmoreGSA.jl each depend on SmoreBase.jl and not on each other.

!!! tierfull
    Install Smore.jl when you want the whole pipeline. Install SmoreBase.jl with only SmoreFit.jl, or with only SmoreGSA.jl, when you need one branch: the names and their behaviour are the same either way, because Smore.jl adds nothing of its own.

    Julia loads by name only the packages that were added to the environment. In an environment where only `Smore` was added, `using SmoreBase` fails and `using Smore` is the line to write. It also brings the module names into scope, so `SmoreBase.name` still reaches a name that SmoreBase.jl does not export.

    The guides for each function live in the documentation of the package that defines it. The tables below link to them.

```julia
using Smore                          # after `pkg> add Smore`
using SmoreBase, SmoreFit, SmoreGSA  # the same names, after `pkg> add SmoreBase SmoreFit SmoreGSA`
```

## SmoreBase.jl: fit the SM and profile its parameters

SmoreBase.jl holds the objects every analysis starts from, fits the SM to the CM output at each CM parameter set, and computes a confidence interval (CI) for each SM parameter.

| Task | Names | Guide |
|:---|:---|:---|
| A first fit | | [Getting started](https://drbergman-lab.github.io/SmoreBase.jl/stable/man/getting_started/) |
| Hold CM output, and say where the CM was run | `CMData`, `GridCMSample`, `ScatteredCMSample`, `CMSample`, `ConditionSpec` | [Data](https://drbergman-lab.github.io/SmoreBase.jl/stable/man/data/) |
| Define the SM, its prior range and the loss | `ODESurrogateModel`, `CustomSurrogateModel`, `ParameterPrior`, `GaussianNLL`, `CustomLoss`, `SMFitProblem` | [Models](https://drbergman-lab.github.io/SmoreBase.jl/stable/man/models/) |
| Fit the SM | `fitSurrogate` | [Fitting](https://drbergman-lab.github.io/SmoreBase.jl/stable/man/fitting/) |
| Profile the SM parameters | `quantifyUncertainty`, `ProfileLikelihood` | [Uncertainty](https://drbergman-lab.github.io/SmoreBase.jl/stable/man/uncertainty/) |
| Sample SM parameters and predictions | `sampleSMParameters`, `sampleSMParametersInBounds`, `sampleSMPredictions` | [Sampling](https://drbergman-lab.github.io/SmoreBase.jl/stable/man/sampling/) |
| Interpolate CI bounds between CM parameter sets | `LinearCIInterp`, `RBFCIInterp` | [CI interpolation](https://drbergman-lab.github.io/SmoreBase.jl/stable/man/ci_interpolation/) |
| ODE SMs, PhysiCell output, plots | | [OrdinaryDiffEq.jl](https://drbergman-lab.github.io/SmoreBase.jl/stable/ext/ode/), [PhysiCellModelManager.jl](https://drbergman-lab.github.io/SmoreBase.jl/stable/ext/pcmm/), [Plotting](https://drbergman-lab.github.io/SmoreBase.jl/stable/ext/plotting/) |
| Your own data container or loss | `AbstractCMData`, `CustomLoss` | [Custom data](https://drbergman-lab.github.io/SmoreBase.jl/stable/extend/custom_data/), [Custom loss](https://drbergman-lab.github.io/SmoreBase.jl/stable/extend/custom_loss/) |

!!! tierbrief
    You build a `CMData` from the CM output, an SM, and a `ParameterPrior`, and put them in an `SMFitProblem`. `fitSurrogate` returns an `SMFitResult`; `quantifyUncertainty` returns one `ProfileLikelihoodResult` per CM parameter set.

!!! tierfull
    `CMData` stores the mean and SD of the CM output, and optionally a full covariance between output variables, for every time, output variable, condition and CM parameter set. The SM is either a system of ODEs (`ODESurrogateModel`, which needs OrdinaryDiffEq.jl loaded) or any Julia function of time and SM parameters (`CustomSurrogateModel`). `ParameterPrior` gives each SM parameter a prior range, from a lower and an upper bound or from one distribution per parameter.

    `fitSurrogate` runs one bounded optimization per CM parameter set. `quantifyUncertainty` with `ProfileLikelihood` then profiles each SM parameter over its prior range (or over the `bounds` given to `ProfileLikelihood`) and reports a CI. A CI side is bounded when the profile crosses its threshold inside the range and open when it does not, in which case the stored bound is `nothing`.

## SmoreFit.jl: posterior on CM parameters

SmoreFit.jl takes the profiles of all CM parameter sets together with real-world data and returns the CM parameter sets that agree with the data.

| Task | Names | Guide |
|:---|:---|:---|
| Build the posterior | `buildPosterior` | [Posterior](https://drbergman-lab.github.io/SmoreFit.jl/stable/man/posterior/) |
| Choose how CM and data are compared | `bridge`, `box_score` keywords | [Bridges](https://drbergman-lab.github.io/SmoreFit.jl/stable/man/bridges/) |
| Identifiability gate and elbow threshold | `IdentifiabilityMatchGate`, `NullGate`, `applyGate`, `elbowThreshold`, `openSides` | [Gate](https://drbergman-lab.github.io/SmoreFit.jl/stable/man/gate/) |
| Read the result | `CMPosteriorResult`, `posteriorSamples`, `posteriorWeights`, `acceptedGrid`, `scoreGrid` | [Results](https://drbergman-lab.github.io/SmoreFit.jl/stable/man/results/) |
| Ask about a CM parameter set between the sampled ones | `posteriorScore`, `inPosterior` | [Interior queries](https://drbergman-lab.github.io/SmoreFit.jl/stable/man/interior/) |
| Your own gate | `AbstractGate` | [Custom gate](https://drbergman-lab.github.io/SmoreFit.jl/stable/extend/custom_gate/) |

!!! tierbrief
    `buildPosterior` fits and profiles the SM against the data, then gives each CM parameter set a score between 0 and 1 for how well its SM-parameter CIs overlap the data's. A CM parameter set is accepted when it passes the gate and its score is above `min_score`.

!!! tierfull
    The data are passed in the same kind of container as CM output, a `CMData` whose CM parameter set dimension has size one. `buildPosterior` fits and profiles the same SM against the data, with the SM prior of the CM-side fits (or of the `SMFitProblem` passed in their place), so both sides are described by CIs of the same SM parameters, and comparing them needs no further CM runs. The settings of the data-side profile come from the `profile_options` keyword (default `ProfileLikelihood()`), not from the profiles of the CM parameter sets.

    The default comparison (`bridge = :box_overlap` with `box_score = :jaccard`) treats each side's CIs as a box in SM-parameter space and scores the overlap of the two boxes: overlap volume divided by the volume of their union. The identifiability gate (`gate = IdentifiabilityMatchGate()`) additionally rejects a CM parameter set whose CIs are open where the data's are bounded, or bounded where the data's are open. `min_score = :elbow` sets the acceptance threshold to the elbow threshold of the scores that pass the gate.

## SmoreGSA.jl: sensitivity

SmoreGSA.jl uses the SM in place of the CM in a global sensitivity analysis of the CM output with respect to the CM parameters.

| Task | Names | Guide |
|:---|:---|:---|
| Run a sensitivity analysis | `runSensitivity`, `EFAST`, `Morris`, `SensitivityResult`, `sensitivity_S1`, `sensitivity_ST` | [Sensitivity](https://drbergman-lab.github.io/SmoreGSA.jl/stable/man/sensitivity/) |
| How CI bounds are interpolated between CM parameter sets | `LinearCIInterp` | [CI interpolation](https://drbergman-lab.github.io/SmoreGSA.jl/stable/man/ci_interpolation/) |
| What is not implemented yet | | [Status](https://drbergman-lab.github.io/SmoreGSA.jl/stable/man/status/) |
| Plot the indices | | [Plotting](https://drbergman-lab.github.io/SmoreGSA.jl/stable/ext/plotting/) |

!!! tierbrief
    `runSensitivity` takes the SM, the profiles of all CM parameter sets, the CM parameter sets themselves and a prior over the CM parameters, and returns sensitivity indices of an SM output with respect to each CM parameter.

!!! tierfull
    A sensitivity method needs the model output at many CM parameter sets that were never simulated. At each of them `runSensitivity` interpolates the SM-parameter CI bounds from the CM parameter sets that were simulated, draws SM parameters inside the interpolated bounds, evaluates the SM, and averages the output. The default output is the value of each output variable at the last time; the `outputFn` keyword replaces it.

    The CM prior is a `ParameterPrior` over the CM parameters. Its range must lie inside the grid of CM parameter sets, because CI bounds are interpolated and never extrapolated.

## How the packages connect

Each row is an object that one step makes and a later step takes.

| Object | Made by | Taken by |
|:---|:---|:---|
| `CMData` with one entry per CM parameter set | you, from CM output | `SMFitProblem` |
| `SMFitProblem` | you | `fitSurrogate`, `quantifyUncertainty`, `sampleSMPredictions`, `runSensitivity`, `buildPosterior` (for the data) |
| `SMFitResult` | `fitSurrogate` | `quantifyUncertainty` |
| `Vector{ProfileLikelihoodResult}`, one per CM parameter set | `quantifyUncertainty` | `buildPosterior`, `runSensitivity` |
| `GridCMSample`, the CM parameter sets | you | `buildPosterior`, `runSensitivity` |
| `CMData` with a single CM parameter set | you, from real-world data | `buildPosterior` |
| `ParameterPrior` over the CM parameters | you | `runSensitivity` |
| `CMPosteriorResult` | `buildPosterior` | `posteriorSamples`, `posteriorWeights`, `acceptedGrid`, `scoreGrid`, `posteriorScore`, `inPosterior`, `applyGate` |
| `SensitivityResult` | `runSensitivity` | `sensitivity_S1`, `sensitivity_ST` |

!!! tierbrief
    The object that joins the packages is the vector of profiles from `quantifyUncertainty`. Its entry `i` belongs to row `i` of the CM sample's `params` matrix, and both `buildPosterior` and `runSensitivity` rely on that order.

!!! tierfull
    **Order of CM parameter sets.** A `GridCMSample` built from one vector per CM parameter lists every combination as a row of `cm_sample.params`, with the first CM parameter varying fastest. Fill the CM parameter set dimension of `CMData` in that same row order. Then the fitted parameters, the profiles, and the scores of the posterior are all in that order too.

    **Grid or scattered.** Both `buildPosterior` and `runSensitivity` take the CM parameter sets as a `GridCMSample`, a `ScatteredCMSample`, or a plain matrix, which `CMSample` turns into a grid when its rows form one. Interpolation of CI bounds between CM parameter sets is implemented for a grid with `LinearCIInterp`. `buildPosterior` scores the sampled CM parameter sets for either layout and needs the grid only for `scoreGrid`, `acceptedGrid`, `posteriorScore` and `inPosterior`, which throw an error for a scattered sample. `runSensitivity` always interpolates, so it throws an error for a scattered sample.

    **Two branches, one cost.** The posterior and the sensitivity analysis both start from the same profiles. The CM runs, the SM fits and the profiles are done once, and either branch, or both, follows without further CM runs.

!!! tierdev
    The row order of a `GridCMSample` built from axis vectors is that of `Iterators.product` over its sorted axes (`src/types/cm_sample.jl` in SmoreBase.jl); one built from a matrix keeps the rows as given. `reshapeToGrid(cm_sample, v)` puts a per-row vector back on the grid, which is how `acceptedGrid` and `scoreGrid` are defined.

    Both downstream packages call the unexported `SmoreBase._buildBoundsInterpolant(cm_sample, lb_table, ub_table, interp)`. A combination other than `GridCMSample` with `LinearCIInterp` throws there. An open CI side enters the tables as a number: in SmoreFit.jl the edge of the profile range, in SmoreGSA.jl the edge of the SM prior range. The two differ only when the profiles were run with `ProfileLikelihood(bounds = ...)`.

!!! tierjournal "2026-07-02 — Pipeline overview belongs to Smore.jl, not to one notebook"
    Decided: the table of pipeline stages, with the package and names for each, lives in
    this site. It was first written as the closing table of the `cm_posterior_pipeline.jl`
    notebook in SmoreExamples.jl, but it describes the pipeline as a whole
    (pull request #9). A review of that pull request renamed the column "Function" to
    "API", because `SMFitProblem` is a type.

## SmoreExamples.jl: runnable notebooks

SmoreExamples.jl bundles Pluto notebooks that work through the pipeline with plots; it is installed separately (`pkg> add SmoreExamples`).

| Notebook | Shows | Page |
|:---|:---|:---|
| `logistic_growth_pipeline.jl` | Fit, profile, sample predictions, sensitivity | [logistic\_growth\_pipeline](https://drbergman-lab.github.io/SmoreExamples.jl/stable/examples/logistic_growth_pipeline/) |
| `cm_posterior_pipeline.jl` | Posterior on CM parameters, bridges, interior queries | [cm\_posterior\_pipeline](https://drbergman-lab.github.io/SmoreExamples.jl/stable/examples/cm_posterior_pipeline/) |
| `nonidentifiability.jl` | An SM parameter with an open CI | [nonidentifiability](https://drbergman-lab.github.io/SmoreExamples.jl/stable/examples/nonidentifiability/) |
| `single_obs_custom_data.jl` | A custom `AbstractCMData` type | [single\_obs\_custom\_data](https://drbergman-lab.github.io/SmoreExamples.jl/stable/examples/single_obs_custom_data/) |
| `replicate_runs_custom_loss.jl` | A `CustomLoss` on raw replicate runs | [replicate\_runs\_custom\_loss](https://drbergman-lab.github.io/SmoreExamples.jl/stable/examples/replicate_runs_custom_loss/) |

!!! tierbrief
    `list_examples()` lists the notebooks and `run_example("cm_posterior_pipeline.jl")` opens one in Pluto. See [Running the examples](https://drbergman-lab.github.io/SmoreExamples.jl/stable/man/running/).
