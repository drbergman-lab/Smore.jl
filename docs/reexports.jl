# What `using Smore` brings into scope, read from the loaded packages.
#
# docs/src/api.md calls `Main.reexportTable(pkg)` from `@eval` blocks, so the lists on that
# page are generated at build time and cannot drift from the code. This file also checks
# that Smore really re-exports every exported name of the three packages, and stops the
# build if it does not.

using Markdown
using Smore

const REEXPORTED_PACKAGES = (SmoreBase, SmoreFit, SmoreGSA)

# The exported names of `pkg`, without the module's own name, sorted.
reexportedNames(pkg::Module) = sort!(filter(!=(nameof(pkg)), names(pkg)); by = string)

function _reexportKind(x)
    x isa Module && return "module"
    x isa Function && return "function"
    x isa Type && return isabstracttype(x) ? "abstract type" : "type"
    return "constant"
end

# Which package's manual documents the name: the module that owns the object.
function _reexportOwner(pkg::Module, name::Symbol)
    x = getfield(pkg, name)
    owner = x isa Module ? x : parentmodule(x)
    return string(Base.moduleroot(owner), ".jl")
end

"""
    reexportTable(pkg::Module) -> Markdown.MD

A Markdown table with one row per name exported by `pkg`: the name, what kind of object it
is, and the package that defines it.
"""
function reexportTable(pkg::Module)
    io = IOBuffer()
    println(io, "| Name | Kind | Defined in |")
    println(io, "|:---|:---|:---|")
    for name in reexportedNames(pkg)
        x = getfield(pkg, name)
        println(io, "| `", name, "` | ", _reexportKind(x), " | ", _reexportOwner(pkg, name), " |")
    end
    return Markdown.parse(String(take!(io)))
end

# Smore's one promise is that `using Smore` brings every exported name of the three
# packages. Documenter's `checkdocs = :exports` cannot see a break of that promise (it only
# reads docstrings stored in the `Smore` module itself), so it is checked here.
function checkReexports()
    missing_names = String[]
    for pkg in REEXPORTED_PACKAGES
        Base.isexported(Smore, nameof(pkg)) || push!(missing_names, string(nameof(pkg)))
        for name in reexportedNames(pkg)
            ok = Base.isexported(Smore, name) && isdefined(Smore, name) &&
                 getfield(Smore, name) === getfield(pkg, name)
            ok || push!(missing_names, string(nameof(pkg), ".", name))
        end
    end
    isempty(missing_names) ||
        error("`using Smore` does not re-export: " * join(missing_names, ", "))
    return nothing
end

checkReexports()
