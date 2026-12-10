# Architecture

Where to make a change in Smore.jl, and which changes belong in another repository.

## Module map

| Path | What lives there |
|:---|:---|
| `src/Smore.jl` | The whole package: the module docstring and three `@reexport using` lines. |
| `Project.toml` | The dependencies `SmoreBase`, `SmoreFit`, `SmoreGSA` and `Reexport`, and the `[compat]` entry for each. |
| `test/runtests.jl` | A check that the module loads and that the three packages are reachable through it. |
| `docs/make.jl` | The documentation build. Includes `docs/reexports.jl` first, and passes `tierAssets(@__DIR__)` from DocumenterTiers.jl as the site's assets. |
| `docs/reexports.jl` | `reexportTable`, which writes the tables on the API reference page, and `checkReexports`, which stops the build if a name is not re-exported. |
| `docs/Project.toml` | The documentation environment: `Documenter`, `DocumenterTiers`, `Smore`, `OrdinaryDiffEq` and `Random`. |
| `docs/src/index.md` | Home page. |
| `docs/src/man/packages.md` | What each package does and how they connect. |
| `docs/src/man/pipeline.md` | The end-to-end example, run at build time. |
| `docs/src/api.md` | The `Smore` docstring and the generated lists of re-exported names. |
| `docs/src/dev/architecture.md` | This page. |
| `.github/workflows/CI.yml` | Tests on three Julia versions, and the `docs` job that builds and deploys this site. |
| `.github/workflows/CompatHelper.yml` | Opens a pull request when a dependency releases a version outside `[compat]`. |
| `.github/dependabot.yml` | Weekly pull requests for GitHub Actions versions only; Julia dependencies are CompatHelper's, because Dependabot does not read the BergmanLabRegistry. |
| `.github/workflows/TagBot.yml` | Tags a release after a version is registered in the BergmanLabRegistry. |
| `PRD.md` | The specification of the one feature here, the re-export. |
| `AGENTS.md` | Commands, invariants and workflow rules for coding agents. |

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

## Invariants

- **A breaking release of a re-exported package is a breaking release of Smore.jl.** When a `[compat]` entry for `SmoreBase`, `SmoreFit` or `SmoreGSA` moves to a new breaking version, Smore.jl's own version takes a breaking bump as well (the minor version, while below 1.0). This holds when the change arrives in a CompatHelper pull request too. If it is not done, `Pkg.update` gives users of `using Smore` changed behavior under a version number that promises none.
- **`src/Smore.jl` has no export list.** Adding one would mean a new name in a package silently fails to appear. `docs/reexports.jl` stops the documentation build if any exported name of the three packages is missing from `Smore`.
- **The documentation environment uses registered versions of the three packages.** Do not `Pkg.develop` them into `docs/`. The end-to-end example is evidence that the released packages work together only if it runs against the releases.
- **`architecture.md` is the one page hidden from the sidebar below Dev depth.** The default `gates` keyword of `tierAssets`, `"dev/architecture" => :dev`, hides every sidebar link whose URL contains `/dev/architecture` while the reader is on a shallower depth (except while this page is the one being read), so the sidebar lists this page only at Dev. Any other Dev-only page needs its own entry in `gates` in `docs/make.jl`; without one it shows at every depth. A `gates` list passed there is used instead of the default, so it must include `"dev/architecture" => :dev`. Gate pages, never the `dev` directory: Documenter.jl deploys the development version of the site under a URL that also contains `/dev/`, so a gate `"dev" => :dev` would hide every page of that version.
- **The depth selector comes from [DocumenterTiers.jl](https://github.com/drbergman-lab/DocumenterTiers.jl), a dependency of the documentation environment.** `tierAssets(@__DIR__)` in `docs/make.jl` writes `docs/src/assets/tiers.css` and `docs/src/assets/tiers.js` when the docs are built, returns them as the site's assets, and checks every page's tier blocks: it warns when blocks are out of order (brief, full, dev) or use an unknown tier name. Do not add copies of the selector's files to this repository; a change to the selector is made in DocumenterTiers.jl.

!!! tierdev
    `.github/workflows/CompatHelper.yml` passes the BergmanLabRegistry to `CompatHelper.main` as well as General. SmoreBase.jl, SmoreFit.jl and SmoreGSA.jl are registered in the BergmanLabRegistry, so a CompatHelper workflow that reads only General proposes no compat bumps for them. It also passes `subdirs = ["", "docs"]`, so that `docs/Project.toml` is read as well as the root `Project.toml`: DocumenterTiers.jl is a dependency of the documentation environment only.

## Tests

```
julia --project=. -e 'using Pkg; Pkg.test()'
```

The suite is one test set, `"Smore"` in `test/runtests.jl`, so there is no smaller unit to run. It checks that `Smore` is a module and that `SmoreBase`, `SmoreFit` and `SmoreGSA` are defined in it. The behavior of the re-exported functions is tested in the packages that define them.

## Documentation build

```
julia --project=docs -e 'using Pkg; Pkg.develop(PackageSpec(path=pwd())); Pkg.instantiate()'
julia --project=docs docs/make.jl
```

Run both from the repository root. The first line is needed once per checkout. On Julia 1.11 and later it also writes a `[sources]` table with the absolute path of the checkout into `docs/Project.toml`; do not commit that table (`git checkout docs/Project.toml` after the first line). The build runs the doctest in the `Smore` docstring and every `@example` block on the home page and the pipeline page; a failure in any of them fails the build. `docs/build/`, `docs/Manifest.toml` and the two files `tierAssets` writes into `docs/src/assets/` are ignored by git.

To run only the doctest:

```
julia --project=docs -e 'using Documenter, Smore; DocMeta.setdocmeta!(Smore, :DocTestSetup, :(using Smore); recursive=true); doctest(Smore)'
```

The site is deployed by the `docs` job of `.github/workflows/CI.yml` (`julia-actions/julia-docdeploy`), on pushes to `main` and on tags. A pull request from a branch of this repository gets a preview under `previews/PR<number>/` of the site (`push_preview=true` in `docs/make.jl`).

!!! tierdev
    Do not add a separate documentation workflow such as `Documentation.yml`. The `docs` job of `CI.yml` already builds and deploys the site, so a second workflow would deploy it twice.

## The common change: a package released a new version

1. For a non-breaking release, nothing changes here. Users get it with `Pkg.update`.
2. For a breaking release, raise that package's entry under `[compat]` in `Project.toml` and give Smore.jl a breaking version bump in the same pull request.
3. Rebuild the documentation. `docs/src/man/pipeline.md` runs against the new release and fails if a name or keyword it uses has changed; fix the page to match the code.
4. Run the tests.
