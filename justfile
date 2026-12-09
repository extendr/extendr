[private]
default:
    @just --list --list-submodules

mod extendr
mod rextendr
mod docs

# Regenerate Rd files in rextendr/ and rebuild its reference pages in docs/
rdocs:
    just rextendr document
    just docs rdocs
    just docs render rextendr
