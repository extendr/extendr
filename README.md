<div align="center">
<img alt="extendr banner" src="docs/static/images/r-and-happy-ferris-overlap.svg" width="400">

# **extendr**: build blazingly fast R packages with Rust!

[![rust test](https://img.shields.io/github/actions/workflow/status/extendr/extendr/platform-check.yml?branch=main&label=Rust%20tests&logo=github)](https://github.com/extendr/extendr/actions/workflows/platform-check.yml)
[![Crates.io](https://img.shields.io/crates/v/extendr-api.svg)](https://crates.io/crates/extendr-api)
[![Documentation](https://img.shields.io/docsrs/extendr-api/latest?label=Rust%20docs)](https://docs.rs/extendr-api)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![DOI](https://joss.theoj.org/papers/10.21105/joss.06394/status.svg)](https://doi.org/10.21105/joss.06394)
[![CRAN status](https://www.r-pkg.org/badges/version/rextendr)](https://CRAN.R-project.org/package=rextendr)
[![rextendr status badge](https://extendr.r-universe.dev/badges/rextendr)](https://extendr.r-universe.dev/rextendr)
[![Lifecycle: stable](https://img.shields.io/badge/lifecycle-stable-brightgreen.svg)](https://lifecycle.r-lib.org/articles/stages.html#stable)
[![R build status](https://github.com/extendr/rextendr/workflows/R-CMD-check/badge.svg)](https://github.com/extendr/rextendr/actions)
</div>

## Usage

With extendr, you can write Rust code like this:

```rust
use extendr_api::prelude::*;

#[extendr]
fn hello(name: String) -> String {
    format!("Hello {name}!")
}

extendr_module! {
    mod helloextendr;
    fn hello;
}
```

and then in R you can call it like this:

```r
hello("world")
#> [1] "Hello world!"
```

## Get started

For a complete example of an R package from start to finish, see the [heck example](https://extendr.rs/example/). 

For software setup, see the [installation guide](https://extendr.rs/installation/).

## Documentation

Want to learn more? See our [official documentation](https://extendr.rs/).

## Support

Having trouble? Get help in our official [Discord channel](https://discord.gg/7hmApuc) 
or in our [Github Discussions](https://github.com/extendr/extendr/discussions).
If you find a bug, submit an [issue](https://github.com/extendr/extendr/issues).

## Contributing

Want to chip in? **New contributors are always welcome!** Check out our 
[Contributor Guide](https://extendr.rs/contributing/) for how to get started. Or 
come join us on [Discord](https://discord.gg/7hmApuc) to meet other maintainers.

As a heads-up, you will probably want to install the `just` command runner from
<https://github.com/casey/just> (or `cargo install just`). You can see available 
recipes in this repository by calling `just --list` or `just` with no arguments.

Please also note that this project is published with a [Contributor Code of
Conduct](https://github.com/extendr/extendr/blob/main/CODE-OF-CONDUCT.md).
By participating in this project you agree to abide by its terms.
