# End-to-end pipeline

One example from complex model (CM) output on a grid of CM parameter sets to the CM parameter sets that agree with data, followed by a sensitivity analysis from the same profiles.

!!! tierbrief
    The surrogate model (SM) is logistic growth, `du = r·u·(1 − u/K)`, with SM parameters `r` and `K`. The CM output and the data are synthetic, so the example runs in seconds and the answer is known. `ODESurrogateModel` needs `using OrdinaryDiffEq`.

!!! tierfull
    The steps are the ones of a real analysis: hold the CM output in a `CMData`, fit the SM at every CM parameter set, profile the SM parameters, then either compare the profiles with data (`buildPosterior`) or use them for a sensitivity analysis (`runSensitivity`). Only the first step differs in real use, where the numbers come from CM runs.

    Every code block on this page is run when the documentation is built, and each block continues from the ones above it.

```@example pipeline
using Smore
using OrdinaryDiffEq   # needed for ODESurrogateModel
using Random           # for Random.seed!
nothing # hide
```

## CM output

Put the mean and SD of the CM output, for every time and every CM parameter set, into a `CMData`.

!!! tierbrief
    `GridCMSample` lists the CM parameter sets, one per row of `cm_sample.params`. `CMData` takes the mean and SD as arrays with one column per CM parameter set, in the same order as those rows.

!!! tierfull
    The stand-in for the CM has two CM parameters, `cm_r` and `cm_K`, and its output is a logistic curve with growth rate `cm_r` and carrying capacity `cm_K`. It is "run" on a 5 × 5 grid, 25 CM parameter sets in all. The SD of 0.4 plays the part of the spread between replicate runs.

    `GridCMSample` takes one vector of values per CM parameter and forms every combination, with the first CM parameter varying fastest. The arrays given to `CMData` are `[n_times × n_cm_param_sets]` here; the keywords `times` and `cm_param_sets` say which dimension is which. `CMData` stores them with four dimensions: time, output variable, condition, CM parameter set.

```@example pipeline
y0 = 0.01
logistic(t, r, K) = K / (1 + (K / y0 - 1) * exp(-r * t))   # stand-in for the CM
times = collect(0.0:2.0:20.0)

cm_sample = GridCMSample(0.5:0.05:0.7, 3.6:0.3:4.8; names = ["cm_r", "cm_K"])
n_sets    = size(cm_sample.params, 1)

cm_mean = [logistic(t, cm_sample.params[i, 1], cm_sample.params[i, 2])
           for t in times, i in 1:n_sets]
cm_sd   = fill(0.4, size(cm_mean))
cm_data = CMData(mean = cm_mean, sd = cm_sd, times = times, cm_param_sets = n_sets)

size(cm_data.μ)   # (times, output variables, conditions, CM parameter sets)
```

!!! tierdev
    `CMData` matches each dimension of the input arrays to an axis by its size, so the 11 times and 25 CM parameter sets need no `dim_order`. When two axes have the same size, `dim_order` is required. `mean`/`sd` and `μ`/`σ` are the same keywords under two spellings.

## The SM and its prior range

Define the SM, give each SM parameter a prior range, and bundle both with the CM output.

!!! tierbrief
    `ODESurrogateModel` takes the right-hand side of the ODE, the initial state and a solver. `ParameterPrior` takes the lower and upper ends of the prior range of each SM parameter. `SMFitProblem` bundles the SM, the CM output and the prior.

!!! tierfull
    The ODE function has the in-place form `f!(du, u, p, t)` of OrdinaryDiffEq.jl, with the SM parameters in `p`: here `p[1]` is `r` and `p[2]` is `K`. The solution is returned at the times of the `CMData`.

    The prior range does two jobs. The fit searches inside it, and each profile covers it from end to end, so it should be wide enough to contain every value the SM parameters could plausibly take at any CM parameter set.

    `SMFitProblem` uses the loss `GaussianNLL()` unless another is given: the Gaussian negative log-likelihood of the CM mean given the SM curve, with the CM SD as the noise level.

```@example pipeline
sm = ODESurrogateModel(
    ode_fn = (du, u, p, t) -> (du[1] = p[1] * u[1] * (1 - u[1] / p[2])),
    y0     = [y0],
    solver = Tsit5(),
)
prior   = ParameterPrior([0.05, 0.5], [2.0, 10.0]; names = ["r", "K"])
problem = SMFitProblem(sm, cm_data, prior)
nothing # hide
```

## Fit the SM

Fit the SM to the CM output at every CM parameter set.

!!! tierbrief
    `fitSurrogate` returns an `SMFitResult`. Its `parameters` field has one row per CM parameter set and one column per SM parameter.

!!! tierfull
    The second argument is the starting value of the SM parameters. A vector is used for every CM parameter set; a matrix with one row per CM parameter set gives each its own; with no second argument the fit starts from the median of each prior. Each CM parameter set is fitted separately, and the `executor` keyword (`:serial`, `:threads`, `:distributed`, or a function that behaves like `map`) chooses how the fits are run.

    Here the CM output is itself logistic, so the fitted `r` and `K` reproduce `cm_r` and `cm_K`. The first three rows are shown beside the CM parameter sets they belong to.

```@example pipeline
fit = fitSurrogate(problem, [0.5, 4.0])   # starting values of r and K
all(fit.converged)
```

```@example pipeline
hcat(cm_sample.params[1:3, :], round.(fit.parameters[1:3, :]; digits = 3))   # cm_r, cm_K, r, K
```

## Profile the SM parameters

Compute a profile and a confidence interval (CI) for each SM parameter at every CM parameter set.

!!! tierbrief
    `quantifyUncertainty` with `ProfileLikelihood` returns a vector with one `ProfileLikelihoodResult` per CM parameter set, in the order of the rows of `cm_sample.params`. Each holds one `ProfileCurve` per SM parameter, with the CI ends in `ci_lower` and `ci_upper`.

!!! tierfull
    For each SM parameter, the profile fixes that parameter at `n_points` values across the prior range, fits the remaining SM parameters again at each value, and records the log-likelihood. The CI is the set of values whose log-likelihood is within a threshold of the best fit; `confidence_level` (default 0.95) sets the threshold.

    A CI side is bounded when the profile crosses the threshold inside the prior range, and open when it does not; an open side is stored as `nothing`. `openSides` reports this as a matrix with one row per SM parameter and a column for each side. In this example every side is bounded.

    A fourth argument selects CM parameter sets: an integer returns the single result for that one, and a vector of integers returns results for those.

```@example pipeline
uq = quantifyUncertainty(ProfileLikelihood(n_points = 25), problem, fit)
[(pc.parameter_name, round(pc.ci_lower; digits = 3), round(pc.ci_upper; digits = 3))
 for pc in uq[1].profiles]   # CIs at the first CM parameter set
```

```@example pipeline
any(any(openSides(u)) for u in uq)   # is any CI side open?
```

## Posterior on CM parameters

Compare the profiles with data to find the CM parameter sets that agree with the data.

!!! tierbrief
    The data go in a `CMData` with a single CM parameter set. `buildPosterior` gives every CM parameter set a score between 0 and 1 and accepts those that pass the gate with a score above `min_score`. Read the result with `post.accepted`, `posteriorSamples`, `acceptedGrid` and `scoreGrid`.

!!! tierfull
    The data here are synthetic too: the stand-in CM evaluated at `cm_r = 0.62`, `cm_K = 4.3`, a CM parameter set that is not on the grid, with the same SD. In real use this is the measured mean and SD at each time.

    `buildPosterior` fits the SM to the data and profiles it, taking the SM prior from the CM-side profiles. Each side now has a CI for `r` and a CI for `K`, which together form a box in SM-parameter space. The default score of a CM parameter set is the volume of the overlap of its box with the data's box, divided by the volume of their union. With the default `min_score = 0.0`, every CM parameter set whose box overlaps the data's box at all is accepted.

    `scoreGrid` returns the scores on the grid, with `cm_r` along the rows and `cm_K` along the columns. The scores are highest near the CM parameter set the data came from, between the third and fourth values of each CM parameter.

    Scores are informative only when the CM parameter sets are close enough together that the CIs of neighbouring ones overlap. The spacing of this grid and the SD were chosen so that they do. See [Interior queries](https://drbergman-lab.github.io/SmoreFit.jl/stable/man/interior/) in the SmoreFit.jl documentation for the note on CM sampling density.

```@example pipeline
obs_mean = [logistic(t, 0.62, 4.3) for t in times]
obs      = CMData(mean = obs_mean, sd = fill(0.4, length(times)), times = times)

post = buildPosterior(sm, obs, uq, cm_sample)
count(post.accepted)   # number of accepted CM parameter sets, out of 25
```

```@example pipeline
round.(scoreGrid(post); digits = 2)
```

!!! tierdev
    `buildPosterior(sm, data, uq_results, cm_sample)` builds `SMFitProblem(sm, data, uq_results[1].fit_result.prior; loss)` and calls the method that takes a problem; pass a problem yourself to use another prior for the data. The data-side profile uses `profile_options = ProfileLikelihood()`, 50 points, whatever settings the CM-side profiles used.

!!! tierjournal "2026-11-12 — Smore.jl 0.7.0 takes SmoreFit.jl 0.6, whose default box score is the Jaccard index"
    SmoreFit.jl 0.6 changed the default `box_score` of the `:box_overlap` bridge from
    `:data_normalized` to `:jaccard`, so default scores changed for every caller. Smore.jl
    re-exports SmoreFit.jl, so its compat entry moved to 0.6 with a breaking release of its
    own, 0.7.0 (pull request #14).

### A stricter posterior

Add the identifiability gate and set the acceptance threshold to the elbow threshold of the scores.

!!! tierbrief
    `gate = IdentifiabilityMatchGate()` rejects a CM parameter set whose CI sides are not open and bounded in the same places as the data's. `min_score = :elbow` picks the threshold from the scores; the value used is stored in `post.min_score`.

!!! tierfull
    The scores, sorted from highest to lowest, usually fall quickly and then level off. The elbow threshold is the score at the point where that happens, and CM parameter sets with a higher score are accepted. It is computed from the scores of the CM parameter sets that pass the gate.

    In this example every CI side is bounded, for the data and for all CM parameter sets, so every CM parameter set passes the gate and the smaller posterior is the work of the threshold alone.

    `posteriorSamples` returns the accepted CM parameter sets, one per row. `acceptedGrid` returns the same answer on the grid, as `true` and `false`.

```@example pipeline
post = buildPosterior(sm, obs, uq, cm_sample;
                      gate = IdentifiabilityMatchGate(), min_score = :elbow)
round(post.min_score; digits = 3)   # the elbow threshold
```

```@example pipeline
posteriorSamples(post)   # accepted CM parameter sets: cm_r, cm_K
```

```@example pipeline
acceptedGrid(post)   # rows: cm_r, columns: cm_K
```

### Between the CM parameter sets

Score a CM parameter set that was not simulated.

!!! tierbrief
    `posteriorScore` and `inPosterior` take a CM parameter set anywhere inside the grid.

!!! tierfull
    The CI bounds of the surrounding CM parameter sets are interpolated to the requested one, and the interpolated box is scored against the data's box in the same way. This needs a `GridCMSample` and the `:box_overlap` or `:data_trace_in_box` bridge. Below, the CM parameter set the data came from is queried.

```@example pipeline
round(posteriorScore(post, [0.62, 4.3]); digits = 3), inPosterior(post, [0.62, 4.3])
```

## Sensitivity

Use the same profiles for a global sensitivity analysis of the SM output with respect to the CM parameters.

!!! tierbrief
    `runSensitivity` takes a method (`EFAST` or `Morris`), the problem, the profiles, the CM parameter sets and a prior over the CM parameters. `sensitivity_S1` and `sensitivity_ST` return the first-order and total-order indices, one row per output and one column per CM parameter.

!!! tierfull
    The prior over the CM parameters is a `ParameterPrior` like the one for the SM parameters. Its range must lie inside the grid of CM parameter sets; here it is the whole grid.

    At each CM parameter set the method asks for, `runSensitivity` interpolates the CI bounds of the SM parameters, draws `n_sm_samples` (default 16) sets of SM parameters inside them, evaluates the SM, and averages the output. The default output is the value at the last time.

    Both the draws of SM parameters and the sensitivity method itself use random numbers. `Random.seed!` before the call makes the result repeatable. The `rng` keyword of `runSensitivity` controls only the draws of SM parameters, so passing `rng` alone does not.

    The curve has reached its plateau by the last time, so that output depends almost only on the carrying capacity, `cm_K`. The second call uses `outputFn` to take the value at the fourth time, `t = 6`, during the growth phase, where the growth rate `cm_r` matters instead.

```@example pipeline
cm_prior = ParameterPrior([0.5, 3.6], [0.7, 4.8]; names = ["cm_r", "cm_K"])

Random.seed!(1)
sens = runSensitivity(EFAST(n_samples = 200), problem, uq, cm_sample, cm_prior)
round.(sensitivity_S1(sens); digits = 3), round.(sensitivity_ST(sens); digits = 3)   # cm_r, cm_K
```

```@example pipeline
Random.seed!(1)
early = runSensitivity(EFAST(n_samples = 200), problem, uq, cm_sample, cm_prior;
                       outputFn = prediction -> [prediction[4, 1]])
round.(sensitivity_S1(early); digits = 3), round.(sensitivity_ST(early); digits = 3)
```

!!! tierdev
    `runSensitivity(method, problem, ...)` takes the SM, the times and the conditions from `problem` and ignores its prior and loss. `outputFn` receives the SM prediction, a matrix `[n_times × n_variables]`, and must return a vector. `rng` is passed to `sampleSMParametersInBounds` and not to `GlobalSensitivity.gsa`, which draws from `Random.default_rng()`. For `Morris`, `sensitivity_S1` returns the mean absolute elementary effects and `sensitivity_ST` returns `nothing`.

## Where next

| To learn about | Read |
|:---|:---|
| Every option of the data containers and SMs | [Data](https://drbergman-lab.github.io/SmoreBase.jl/stable/man/data/) and [Models](https://drbergman-lab.github.io/SmoreBase.jl/stable/man/models/) in SmoreBase.jl |
| Profiles, open CI sides and the `bounds` option | [Uncertainty](https://drbergman-lab.github.io/SmoreBase.jl/stable/man/uncertainty/) in SmoreBase.jl |
| Every keyword of `buildPosterior` | [Posterior](https://drbergman-lab.github.io/SmoreFit.jl/stable/man/posterior/) in SmoreFit.jl |
| The identifiability gate and the elbow threshold | [Gate](https://drbergman-lab.github.io/SmoreFit.jl/stable/man/gate/) in SmoreFit.jl |
| Sensitivity methods and their results | [Sensitivity](https://drbergman-lab.github.io/SmoreGSA.jl/stable/man/sensitivity/) in SmoreGSA.jl |
| The same pipeline with plots | [SmoreExamples.jl](https://drbergman-lab.github.io/SmoreExamples.jl/stable/) |

!!! tierdev
    Documenter.jl runs this page at every build with the registered versions of SmoreBase.jl, SmoreFit.jl and SmoreGSA.jl that `docs/Project.toml` resolves to. A change to a name or keyword used here, in any of the three packages, fails the documentation build of Smore.jl, which is how this page stays true.

!!! tierjournal "2026-12-07 — One end-to-end example, run at build time"
    Decided: this page is the single end-to-end example of the Smore family, and it is run
    by Documenter (`@example`) with `using Smore` against the registered versions of the
    three packages, never against development copies. The SM is logistic growth as an
    `ODESurrogateModel`, the running example shared by all five documentation sites.
    `OrdinaryDiffEq` was added to `docs/Project.toml` for it.
