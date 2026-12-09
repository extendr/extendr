[private]
default:
    @just --list --list-submodules

mod extendr
mod rextendr
mod docs

# Regenerate Rd files in rextendr/ and rebuild its reference pages in docs/
doc-r:
    just rextendr document
    just docs rd2qmd
    just docs render rextendr
