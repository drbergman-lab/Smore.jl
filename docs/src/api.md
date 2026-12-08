```@meta
CurrentModule = Smore
```

# API reference

`using Smore` brings one name of its own, the module `Smore`, and every name exported by SmoreBase.jl, SmoreFit.jl and SmoreGSA.jl.

!!! tierbrief
    The tables below list every re-exported name by package, each once, starting with the package's module. They are read from the loaded packages when this site is built, so they match the versions the site was built with. The docstring of each name is on the API page of its own package, linked under each heading, and at the REPL (`?fitSurrogate`).

!!! tierfull
    Smore.jl defines no functions or types, so this page holds one docstring, that of the module. A name in the tables behaves exactly as it does when its own package is loaded directly: `Smore.fitSurrogate` and `SmoreBase.fitSurrogate` are the same function.

    The three modules are exported as well. After `using Smore`, a name that a package does not export is reached through its module, for example `SmoreFit.gateScores`.

```@docs
Smore
```

!!! tierdev
    The tables are produced by `reexportTable` in `docs/reexports.jl`, which `docs/make.jl` includes before the build. The same file stops the build if any exported name of the three packages is not exported by `Smore`.

    Documenter.jl's `checkdocs = :exports` reads the docstrings stored in the modules listed in `makedocs(modules = ...)`, here only `Smore`. It therefore checks that the `Smore` docstring appears on this page, and it does not look at the docstrings of re-exported names, which are stored in the packages that define them. Whether each of those has a docstring is checked by the same setting in the documentation build of its own package.

!!! tierjournal "2026-07-02 — No copy of the sub-packages' specifications in this repository"
    Decided: `PRD.md` in this repository was cut down to the re-export feature and a table
    of links to each package's own `PRD.md`. It had carried a full copy of every package's
    specification, which still described `custom_error_fn`, `ParameterBounds` and a Makie
    extension after all three were gone from the packages.
    Rejected: keeping a short summary of each feature here. A summary detailed enough to be
    useful goes stale the same way.
    The same day the README's copy of each package's implementation checklist was replaced
    by links, for the same reason. This page follows the rule: it lists names and links to
    the docstrings, and copies none of them.

## From SmoreBase.jl

Docstrings: [SmoreBase.jl API reference](https://drbergman-lab.github.io/SmoreBase.jl/stable/api/).

```@eval
Main.reexportTable(Main.SmoreBase)
```

## From SmoreFit.jl

Docstrings: [SmoreFit.jl API reference](https://drbergman-lab.github.io/SmoreFit.jl/stable/api/).

```@eval
Main.reexportTable(Main.SmoreFit)
```

## From SmoreGSA.jl

Docstrings: [SmoreGSA.jl API reference](https://drbergman-lab.github.io/SmoreGSA.jl/stable/api/).

!!! tierfull
    SmoreGSA.jl also exports `GridCMSample` and `ScatteredCMSample` from SmoreBase.jl, which are listed under SmoreBase.jl above, and `Morris` from GlobalSensitivity.jl, so that a sensitivity analysis needs no further `using` line. The last column of the table says where each name is defined.

```@eval
Main.reexportTable(Main.SmoreGSA)
```
