---
title: Vendor Rust dependencies
slug: vendor_crates
weight: 18
extra:
  functions: [vendor_crates, vendor_pkgs]
  sources: [R/cran-compliance.R]
  lifecycle: deprecated
---

`vendor_crates()` is used to package the dependencies as required by CRAN. It executes `cargo vendor` on your behalf creating a `vendor/` directory and a compressed `vendor.tar.xz` which will be shipped with package itself. If you have modified your dependencies, you will need need to repackage the vendored dependencies using [`vendor_crates()`](@/rextendr/vendor_crates.md).

[![[Deprecated]](../images/lifecycle-deprecated.svg)](https://lifecycle.r-lib.org/articles/stages.html#deprecated)

`vendor_pkgs()` was renamed to `vendor_crates()`. 

## Usage

```r
vendor_crates(path = ".", quiet = FALSE, overwrite = NULL, clean = FALSE)

vendor_pkgs(path = ".", quiet = FALSE, overwrite = NULL, clean = FALSE)
```

## Arguments

<div class="argument-list">

`path`
:   File path to the package for which to generate wrapper code.

`quiet`
:   Logical indicating whether any progress messages should be generated or not.

`overwrite`
:   Logical scalar or `NULL` indicating whether the files in the `path` should be overwritten. If `NULL` (default), the function will ask the user whether each file should be overwritten in an interactive session or do nothing in a non-interactive session. If `FALSE` and each file already exists, the function will do nothing. If `TRUE`, all files will be overwritten.

`clean`
:   `logical(1)` indicating whether the `vendor/` directory should be removed after creating the `vendor.tar.xz` file. Defaults to `FALSE`.

</div>

## Value

- `vendor_crates()` returns a data.frame with two columns `crate` and `version`

## Examples

```r
vendor_crates()
```
