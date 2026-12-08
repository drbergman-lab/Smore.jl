# Architecture

Where to make a change in Smore.jl, and which changes belong in another repository.

## Module map

| Path | What lives there |
|:---|:---|
| `src/Smore.jl` | The whole package: the module docstring and three `@reexport using` lines. |
| `Project.toml` | The dependencies `SmoreBase`, `SmoreFit`, `SmoreGSA` and `Reexport`, and the `[compat]` entry for each. |
| `test/runtests.jl` | A check that the module loads and that the three packages are reachable through it. |
| `docs/make.jl` | The documentation build. Includes `docs/journal.jl` and `docs/reexports.jl` first. |
| `docs/journal.jl` | Collects the `!!! tierjournal` blocks into `docs/src/dev/journal.md` and warns when tier blocks are out of order. |
| `docs/reexports.jl` | `reexportTable`, which writes the tables on the API reference page, and `checkReexports`, which stops the build if a name is not re-exported. |
| `docs/Project.toml` | The documentation environment: `Documenter`, `Smore`, `OrdinaryDiffEq` and `Random`. |
| `docs/src/index.md` | Home page. |
| `docs/src/man/packages.md` | What each package does and how they connect. |
| `docs/src/man/pipeline.md` | The end-to-end example, run at build time. |
| `docs/src/api.md` | The `Smore` docstring and the generated lists of re-exported names. |
| `docs/src/dev/architecture.md` | This page. |
| `docs/src/dev/journal.md` | Generated. Edit the `!!! tierjournal` blocks on the other pages instead. |
| `docs/src/assets/tiers.css`, `docs/src/assets/tiers.js` | The depth selector. Shared with the other four sites of the family. |
| `.github/workflows/CI.yml` | Tests on three Julia versions, and the `docs` job that builds and deploys this site. |
| `.github/workflows/CompatHelper.yml` | Opens a pull request when a dependency releases a version outside `[compat]`. |
| `.github/workflows/TagBot.yml` | Tags a release after a version is registered in the BergmanLabRegistry. |
| `PRD.md` | The specification of the one feature here, the re-export. |
| `AGENTS.md`, `CLAUDE.md` | Commands and invariants; workflow rules. |

Function, type and model code does not live here. It belongs in SmoreBase.jl, SmoreFit.jl or SmoreGSA.jl; worked examples and model-specific code belong in SmoreExamples.jl.

## What `using Smore` does

```julia
module Smore

using Reexport

@reexport using SmoreBase
@reexport using SmoreFit
@reexport using SmoreGSA

end
```

`@reexport using X` loads `X` and exports from `Smore` every name that `X` exports, including the module name `X` itself. There is no list of names in this repository: a name added to the exports of one of the three packages is available through `using Smore` as soon as the installed version of that package has it.

Which versions can be installed is set by `[compat]` in `Project.toml`. That section is the only part of this repository that changes when the packages change.

!!! tierjournal "2026-05-21 — One repository per package; Smore.jl keeps only the re-export"
    Decided: SmoreBase.jl, SmoreFit.jl and SmoreGSA.jl each moved to their own repository
    and are registered separately. This repository keeps `src/Smore.jl`, `Project.toml`, CI and
    documentation. Before this, from 2026-05-19, the three were sub-directories of this
    repository joined by a `[workspace]` in `Project.toml`, a layout chosen so that each
    could later be moved out without restructuring. Feature work and tests for the three
    moved with them.

## Invariants

- **A breaking release of a re-exported package is a breaking release of Smore.jl.** When a `[compat]` entry for `SmoreBase`, `SmoreFit` or `SmoreGSA` moves to a new breaking version, Smore.jl's own version takes a breaking bump as well (the minor version, while below 1.0). This holds when the change arrives in a CompatHelper pull request too. If it is not done, `Pkg.update` gives users of `using Smore` changed behaviour under a version number that promises none.
- **`src/Smore.jl` has no export list.** Adding one would mean a new name in a package silently fails to appear. `docs/reexports.jl` stops the documentation build if any exported name of the three packages is missing from `Smore`.
- **The documentation environment uses registered versions of the three packages.** Do not `Pkg.develop` them into `docs/`. The end-to-end example is evidence that the released packages work together only if it runs against the releases.
- **Only `architecture.md` and `journal.md` live under `docs/src/dev/`.** The depth selector hides exactly those two from the sidebar below the Dev and Journal depths. Documenter.jl deploys the development version of the site under a URL that also contains `/dev/`, so the selector matches the two file names and not the directory.
- **`docs/src/assets/tiers.css`, `docs/src/assets/tiers.js` and `docs/journal.jl` are the same files in all five repositories.** Change them in all five or not at all.

!!! tierjournal "2026-07-02 — A breaking sub-package release bumps Smore.jl too"
    SmoreBase.jl and SmoreFit.jl both released 0.4.0 with breaking changes. Because
    `@reexport` forwards their exports unchanged, those were breaking changes for anyone
    who writes `using Smore`. Decided: Smore.jl went from 0.3.0 to 0.4.0 with the new
    compat entries (pull request #7). Smore.jl had taken the same kind of bump when the
    three packages' compat entries moved to 0.2 on 2026-06-23 (Smore.jl 0.2.0) and to 0.3
    on 2026-07-01 (Smore.jl 0.3.0). The practice was first written down as a rule in
    `PRD.md` on 2026-11-12 (pull request #13).

!!! tierjournal "2026-10-26 — CompatHelper, not Dependabot, for Julia dependencies"
    Decided: add the upstream `CompatHelper.yml`, set to read the BergmanLabRegistry as
    well as General, so that compat bumps are proposed for the lab's own packages
    (pull request #10). Rejected: Dependabot, which does not support private registries.
    `.github/dependabot.yml` is unchanged and still lists the `github-actions` and `julia`
    ecosystems.

## Tests

```
julia --project=. -e 'using Pkg; Pkg.test()'
```

The suite is one test set, `"Smore"` in `test/runtests.jl`, so there is no smaller unit to run. It checks that `Smore` is a module and that `SmoreBase`, `SmoreFit` and `SmoreGSA` are defined in it. The behaviour of the re-exported functions is tested in the packages that define them.

## Documentation build

```
julia --project=docs -e 'using Pkg; Pkg.develop(PackageSpec(path=pwd())); Pkg.instantiate()'
julia --project=docs docs/make.jl
```

Run both from the repository root. The first line is needed once per checkout. On Julia 1.11 and later it also writes a `[sources]` table with the absolute path of the checkout into `docs/Project.toml`; do not commit that table (`git checkout docs/Project.toml` after the first line). The build runs the doctest in the `Smore` docstring and every `@example` block on the home page and the pipeline page; a failure in any of them fails the build. `docs/build/` and `docs/Manifest.toml` are ignored by git.

To run only the doctest:

```
julia --project=docs -e 'using Documenter, Smore; DocMeta.setdocmeta!(Smore, :DocTestSetup, :(using Smore); recursive=true); doctest(Smore)'
```

The site is deployed by the `docs` job of `.github/workflows/CI.yml` (`julia-actions/julia-docdeploy`), on pushes to `main` and on tags.

!!! tierjournal "2026-12-07 — Tiered documentation; deployment stays in CI.yml"
    Decided: the site uses the depth selector (Code, Brief, Full, Dev, Journal) shared by
    the five packages of the family, with two departures from the stock setup. The
    selector's sidebar gate matches `/dev/architecture` in place of `/dev/`, because
    Documenter.jl serves the development version of the site under `/dev/`. And the site is
    still deployed by the existing `docs` job in `CI.yml`; a separate documentation
    workflow would deploy twice.

!!! tierjournal "2026-11-12 — progress.md removed"
    The session journal `progress.md` was dropped from the workflow and deleted
    (pull request #13). Its entries about this repository, read from the git history, are
    the source of the notes on this site dated May and July 2026.

## The common change: a package released a new version

1. For a non-breaking release, nothing changes here. Users get it with `Pkg.update`.
2. For a breaking release, raise that package's entry under `[compat]` in `Project.toml` and give Smore.jl a breaking version bump in the same pull request.
3. Rebuild the documentation. `docs/src/man/pipeline.md` runs against the new release and fails if a name or keyword it uses has changed; fix the page to match the code.
4. Run the tests.

!!! tierjournal "2026-11-19 — Example of the common change: SmoreFit.jl 0.7"
    SmoreFit.jl 0.7 added fields to `CMPosteriorResult` that record how a posterior was
    built. Pull request #15 raised `SmoreFit = "0.7"` under `[compat]` and bumped Smore.jl
    to 0.8.0; no file but `Project.toml` changed. The same was done for SmoreFit.jl 0.6 on
    2026-11-12 (pull request #14, Smore.jl 0.7.0) and for the 0.5 releases of all three
    packages on 2026-10-29 (pull request #12, Smore.jl 0.6.0).
