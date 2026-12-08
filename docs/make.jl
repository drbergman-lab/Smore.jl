using Smore
using Documenter

include("journal.jl")     # regenerates docs/src/dev/journal.md, checks tier order
include("reexports.jl")   # reexportTable, used by docs/src/api.md; checks the re-exports

DocMeta.setdocmeta!(Smore, :DocTestSetup, :(using Smore); recursive=true)

makedocs(;
    modules=[Smore],
    repo=Remotes.GitHub("drbergman-lab", "Smore.jl"),   # source links need no GitHub `origin`
    authors="Daniel Bergman <danielrbergman@gmail.com> and contributors",
    sitename="Smore.jl",
    format=Documenter.HTML(;
        canonical="https://drbergman-lab.github.io/Smore.jl",
        edit_link="main",
        assets=["assets/tiers.css", "assets/tiers.js"],
    ),
    pages=[
        "Home" => "index.md",
        "Manual" => [
            "The three packages" => "man/packages.md",
            "End-to-end pipeline" => "man/pipeline.md",
        ],
        "API reference" => "api.md",
        "Developers" => [
            "Architecture" => "dev/architecture.md",
            "Journal" => "dev/journal.md",
        ],
    ],
    checkdocs=:exports,
)

deploydocs(;
    repo="github.com/drbergman-lab/Smore.jl",
    devbranch="main",
)
