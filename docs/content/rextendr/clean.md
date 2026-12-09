---
title: Clean Rust binaries and package cache.
slug: clean
weight: 2
extra:
  functions: [clean]
  sources: [R/clean.R]
---

 Removes Rust binaries (such as `.dll`/`.so` libraries), C wrapper object files, invokes `cargo clean` to reset cargo target directory (found by default at `pkg_root/src/rust/target/`). Useful when Rust code should be recompiled from scratch. 

## Usage

```r
clean(path = ".", echo = TRUE)
```

## Arguments

<div class="argument-list">

`path`
:   character scalar, path to R package root.

`echo`
:   logical scalar, should cargo command and outputs be printed to console (default is `TRUE`)

</div>

## Value

 character vector with names of all deleted files (invisibly). 

## Examples

```r
clean()
```
