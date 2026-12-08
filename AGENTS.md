# AGENTS.md — Smore.jl

Smore.jl is the package that loads SmoreBase.jl, SmoreFit.jl and SmoreGSA.jl together. Its whole
source is `src/Smore.jl`: a module docstring and three `@reexport using` lines. It defines no
functions or types. Everything a user calls after `using Smore` is defined in one of the three
packages, each in its own repository.

Workflow rules (design brief, branching, when to commit, definition of done) and naming
conventions are in [CLAUDE.md](CLAUDE.md). This file holds the commands, paths and invariants.

## Entry points

| Path | What it is |
|---|---|
| `src/Smore.jl` | The module. No export list: `@reexport` forwards every export of the three packages. |
| `Project.toml` | `[deps]` and `[compat]` for `SmoreBase`, `SmoreFit`, `SmoreGSA`, `Reexport`. |
| `test/runtests.jl` | One test set, `"Smore"`. |
| `docs/make.jl` | Documentation build. Includes `docs/reexports.jl`; takes the depth selector from DocumenterTiers.jl through `tierAssets(@__DIR__)`. |
| `docs/Project.toml` | Documentation environment, including `DocumenterTiers`. |
| `docs/src/man/pipeline.md` | End-to-end example. Every block is run at build time. |
| `docs/src/api.md` | The `Smore` docstring and generated tables of re-exported names. |
| `docs/src/dev/architecture.md` | File map, invariants, how to make the common change. |
| `PRD.md` | Specification of the re-export feature. |

## Commands

Run all of them from the repository root.

```
# tests (there is one test set, so there is no single-test command)
julia --project=. -e 'using Pkg; Pkg.test()'

# documentation: set up once per checkout, then build
julia --project=docs -e 'using Pkg; Pkg.develop(PackageSpec(path=pwd())); Pkg.instantiate()'
julia --project=docs docs/make.jl

# doctests only (the one in the Smore docstring)
julia --project=docs -e 'using Documenter, Smore; DocMeta.setdocmeta!(Smore, :DocTestSetup, :(using Smore); recursive=true); doctest(Smore)'
```

A clean documentation build prints no warning except `Skipping deployment`. `docs/build/` and
`docs/Manifest.toml` are not committed.
On Julia 1.11 and later the set-up line also adds a `[sources]` table with the absolute path of
the checkout to `docs/Project.toml`. Never commit it: run `git checkout docs/Project.toml` after
set-up (or remove the table before committing a deliberate change to that file).

To check a name or keyword of a re-exported function, read the installed source:

```
julia --project=docs -e 'using Smore; println(pathof(SmoreBase)); println(pathof(SmoreFit)); println(pathof(SmoreGSA))'
```

## Invariants

- Do not add an export list to `src/Smore.jl`.
- When a `[compat]` entry for `SmoreBase`, `SmoreFit` or `SmoreGSA` moves to a new breaking version,
  give Smore.jl a breaking version bump in the same change. This includes CompatHelper pull
  requests.
- Do not `Pkg.develop` `SmoreBase`, `SmoreFit` or `SmoreGSA` into `docs/`. The documentation is built
  against their registered versions.
- `docs/src/dev/architecture.md` is hidden from the sidebar below Dev depth by the default
  `gates` keyword of `tierAssets` (`"dev/architecture" => :dev`), which matches sidebar links
  whose URL contains `/dev/architecture`. Any other Dev-only page needs its own entry in `gates`;
  without one it shows at every depth. A `gates` list passed in `docs/make.jl` is used instead
  of the default, so it must keep `"dev/architecture" => :dev`. Gate pages, never the `dev`
  directory: the development version of the site is deployed under a URL containing `/dev/`.
- The depth selector comes from DocumenterTiers.jl
  (<https://github.com/drbergman-lab/DocumenterTiers.jl>). `tierAssets(@__DIR__)` in
  `docs/make.jl` writes `docs/src/assets/tiers.css` and `docs/src/assets/tiers.js` when the
  docs are built (both git-ignored) and returns them as the site's assets. Do not add copies of the
  selector's files to this repository; a change to the selector is made in DocumenterTiers.jl.
- In `docs/src/`, tier blocks run `tierbrief`, `tierfull`, the code, `tierdev`, and no code
  block goes inside a tier block. `tierAssets` checks every page at build time and warns when
  blocks are out of order (brief, full, dev) or use an unknown tier name.
- The Installation section is the same text in `README.md` and `docs/src/index.md`, and the
  same form in all five repositories.

## Documentation conventions

- Terms: "complex model (CM)", "surrogate model (SM)", "CM parameter set", "prior range",
  "confidence interval (CI)", a CI side is "open" or "bounded", "identifiability gate", "elbow
  threshold". Package names carry ".jl" in prose.
- Links to another package's site are absolute URLs under
  `https://drbergman-lab.github.io/<Package>.jl/stable/`.
- Every tier (Code, Brief, Full, Dev) describes the package as it is now. History stays in
  `git log` and the pull requests, not on the site.

## Sharp edges

- `checkdocs = :exports` in `docs/make.jl` checks only the `Smore` docstring. Docstrings of
  re-exported names are stored in the packages that define them and are checked in those
  packages' own builds. `docs/reexports.jl` checks the other half: that every exported name of
  the three packages is exported by `Smore`.
- `docs/src/api.md` calls `Main.reexportTable` from `@eval` blocks, so the site must be built
  through `docs/make.jl`, which defines it.
- `test/runtests.jl` checks only that the modules load. `PRD.md` says `Pkg.test()` runs each
  package's own test suite; it does not.
- `Project.toml` has `julia = "1.10"`, but SmoreFit.jl requires 1.10.10, so that is the lowest
  version Smore.jl installs on. The Installation section says 1.10.10.
- Links to the sibling sites are not checked by the build (`linkcheck` is off). They follow a
  fixed table of page paths agreed across the five repositories.
- In `docs/src/man/pipeline.md` the sensitivity calls are made repeatable with `Random.seed!`.
  The `rng` keyword of `runSensitivity` alone is not enough: the sensitivity method draws from
  Julia's global random number generator.
- With only `Smore` in an environment, `using SmoreBase` fails; `using Smore` is the line that
  works. Examples in this repository use `using Smore`.
