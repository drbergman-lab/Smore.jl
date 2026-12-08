# AGENTS.md — Smore.jl

Smore.jl is the package that loads SmoreBase.jl, SmoreFit.jl and SmoreGSA.jl together. Its whole
source is `src/Smore.jl`: a module docstring and three `@reexport using` lines. It defines no
functions or types. Everything a user calls after `using Smore` is defined in one of the three
packages, each in its own repository.

## Read first

- [README.md](README.md): project overview and **Implementation Status** (what is built, what
  remains).
- [PRD.md](PRD.md): behavioral specification for every feature (acceptance criteria and edge
  cases).

Start any feature session by reading the relevant PRD entry and the Implementation Status section of `README.md`.

## Working rules

### Scope

Work in this repo is limited to:
- `src/Smore.jl` (re-export list)
- `Project.toml` (dependency versions)
- Documentation (`README.md`, `docs/`)
- CI configuration (`.github/workflows/`)

Feature work on SmoreBase, SmoreFit, or SmoreGSA belongs in their respective repos. Do **not** access or edit files in `SmoreExamples.jl` or any other repo.

A sibling package `SmoreExamples.jl` holds worked examples and model-specific code. Do **not** add model-specific code to this repo.

### Worktree sessions

When the agent's session runs inside a git worktree (primary working directory ends with `.claude/worktrees/<name>`), **all file reads and writes must use paths rooted at the worktree, not the main repo root.** The main repo may appear as an "Additional working directory" in the environment block — ignore it for file edits.

### Git

Branching:
- Never modify `main` directly.
- Default base branch is `main` unless specified otherwise.
- Branch names: `feature/<short-desc>`.
- After merging, delete the feature branch.

**Never stage or commit without explicit instruction.**
The human reviews diffs and stages files themselves. Do not run `git add`, `git stage`, or `git commit` unless the human explicitly asks you to. You may run read-only git commands (`git status`, `git diff`, `git log`, `git branch`) freely.

### Required workflow for any change

1. Generate a **design brief** in the assistant response **before any code changes**.
2. Wait for human approval.
   1. Update PRD.md to include new feature or changes.
3. Create the feature branch: `git checkout -b feature/<desc>`.
4. Implement in the feature branch only.
5. Update [README.md](README.md) Implementation Status when a feature is complete.
6. Trim PRD.md to reflect final implementation before merging.
7. Tell the human the branch is ready; they will review, stage, and commit.

**Design brief template:**
```
# Design Brief: [Feature/Refactor Name]

## Motivation
[1-2 sentences: why is this change needed?]

## Scope
- **Files affected:** `src/...`
- **New files:** (if applicable)
- **Breaking changes:** Yes/No

## Proposed Architecture
[2-3 paragraphs or diagram]

## Testing Strategy
- Unit tests for: [list]
- Integration tests: [if applicable]

## Estimated Effort
- Lines of code: ~[estimate]
- Risk level: Low / Medium / High
```

### Definition of done

A feature is complete when **all** of the following are true:

1. **Tests pass:** `julia --project=. -e 'using Pkg; Pkg.test()'` runs green.
2. **Docstrings written:** Every exported function has a docstring with description, arguments, return value, and at least one example.
3. **README updated:** Implementation Status marks the feature complete.
4. **PRD reflects reality:** If implementation deviated, update the PRD entry.
5. **No regressions:** Full test suite has no new failures.

### Naming conventions

- **Functions:** `camelCase` (e.g., `fitSurrogate`, `runSensitivity`, `buildPosterior`)
  - `camelCase` distinguishes function calls from variable/field names, consistent with ModelManager.jl
- **Internal helpers:** `_camelCase` prefix (e.g., `_evaluate`, `_buildObjective`, `_computeCI`)
- **Types / Structs:** `PascalCase` (e.g., `CMData`, `ODESurrogateModel`, `SMFitResult`)
- **Constants / module-level refs:** `snake_case` for internal refs; `SCREAMING_SNAKE_CASE` for env vars
- **Files:** `snake_case.jl` (e.g., `cm_data.jl`, `surrogate_model.jl`)
- **Exported vs internal:** public API exported from the relevant sub-package entrypoint; internal helpers prefixed `_`
- **Unicode field names:** use mathematical Unicode in structs where unambiguous (e.g., `μ`, `σ`, `Σ` in `CMData`)

### Julia environment

- Do not edit `Manifest.toml` or add/bump dependencies without explicit approval.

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

Run all of them from the repository root. The shell may set `JULIA_PROJECT`; always pass `--project` explicitly.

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
