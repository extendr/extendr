---
title: "Using `...` (dots)"
description: ""
weight: 8
---

In R, the special symbol `...` is called "dots". Dots let a function accept any
number of extra arguments. They also play a crucial role in S3 generics, where
they let each method add arguments of its own. For example, the `print()`
generic has only two arguments, `x` and `...`:

```r
print <- function(x, ...) UseMethod("print")
```

The method for data frames adds several more, including `max` and `row.names`:

```r
print.data.frame <- function(
  x,
  ...,
  digits = NULL,
  quote = FALSE,
  right = TRUE,
  row.names = TRUE,
  max = NULL
) {
  # method body
}
```

When you call `print(df, row.names = FALSE)`, the generic doesn't need to know
what `row.names` means. It accepts the argument through `...`, and R passes it
on to `print.data.frame()`, which does.

Dots are lazily evaluated: R doesn't compute their values until something asks
for them. Capturing them, usually with `list(...)`, forces every value to be
computed. Packages like {rlang} and {ellipsis} provide more tools for working
with dots, including ways to capture them without evaluating them.

## Support in extendr

R 4.6.0 added an experimental C API for working with `...` from compiled code,
and extendr v1.0.0 supports it. So, if your package uses `...` with extendr, it
needs R 4.6.0 or later. Add this to your `DESCRIPTION` file:

```
Depends: R (>= 4.6.0)
```

This can be done with

```r
usethis::use_package("R", type = "Depends", min_version = "4.6")
```

To use dots, add an argument of type `Dots` to your function. In the generated R
function, that argument becomes `...`. The argument doesn't have to be called
`dots`, but we recommend it. A function can have only one `Dots` argument, and
it can't have a default.

``` rust
use extendr_api::{dots::Dots, prelude::*, Result};

/// @export
#[extendr]
fn count_dots(dots: Dots) -> usize {
    dots.len()
}
```

``` r
count_dots(1, "a", TRUE)
```

``` output
[1] 3
```

`Dots` works much like a `List` or a `Pairlist`. You can iterate over it, or
look up one item by position or by name with `dots.get(0)` or
`dots.get("width")`. Each item is a `Dot` enum, which is one of:

- `Dot::Value(Robj)`: a value that is already available.
- `Dot::Missing`: an empty argument, such as the middle one in `f(1, , 3)`.
- `Dot::DelayedExpression`: an argument R hasn't evaluated yet.
- `Dot::ForcedExpression`: an argument R has already evaluated.

To get the value stored in a dot, call `dot.value()`. It returns `Ok(None)` for
a missing argument and `Ok(Some(robj))` otherwise. For a delayed expression, it
evaluates the expression first.

## Example: `bullet_list` class

This example creates a new S3 class, `bullet_list`. We do this by creating a new
type, `BulletList`, around the `Strings` type. We implement `TryFrom` and `From`
so the type can be converted from a character vector and back to one.

``` rust
#[derive(Debug, Clone)]
pub struct BulletList(Strings);

impl TryFrom<&Robj> for BulletList {
    type Error = Error;

    fn try_from(robj: &Robj) -> Result<Self> {
        if !robj.inherits("bullet_list") {
            return Err(Error::TypeMismatch(robj.clone()));
        }
        Ok(BulletList(Strings::try_from(robj)?))
    }
}

impl TryFrom<Robj> for BulletList {
    type Error = Error;

    fn try_from(robj: Robj) -> Result<Self> {
        Self::try_from(&robj)
    }
}

impl From<BulletList> for Robj {
    fn from(x: BulletList) -> Self {
        x.0.into()
    }
}
```

Next, we define a new function, `bullet_list()`, with one argument,
`dots: Dots`. It goes through every argument passed to the function and tries to
convert each one to an `Rstr`. If that isn't possible, the value becomes
`NA_character_`.

``` rust
/// @export
#[extendr]
fn bullet_list(dots: Dots) -> Result<BulletList> {
    let mut items = dots
        .into_iter()
        .map(|dot| {
            let dotv = dot.value().ok().flatten();

            match dotv {
                Some(v) => Rstr::try_from(v).unwrap_or(Rstr::na()),
                None => Rstr::na(),
            }
        })
        .collect::<Strings>();

    items.set_class(["bullet_list"])?;
    Ok(BulletList(items))
}
```

Now we can create a custom print method. The `r_name` parameter of the
`#[extendr()]` macro gives it the R name `print.bullet_list`, which is what an
S3 method for `print()` needs. It takes two arguments: `x: BulletList` and
`dots: Dots`. Remember that `Dots` becomes `...` in the R function.

This print method checks `...` for two arguments:

- `symbol` sets what goes in front of each item. The default is `•`.
- `width` sets how many characters of each item are printed.

``` rust
/// @export
#[extendr(invisible, r_name = "print.bullet_list")]
fn print_bullet_list(x: BulletList, dots: Dots) -> Result<BulletList> {
    let width = match dots.get("width") {
        Some(dot) => dot.value()?.map(|w| usize::try_from(&w)).transpose()?,
        None => None,
    };
    let symbol = match dots.get("symbol") {
        Some(dot) => dot.value()?.map(String::try_from).transpose()?,
        None => None,
    }
    .unwrap_or_else(|| "•".to_string());

    for item in x.0.iter() {
        let text: String = if item.is_na() {
            "NA".to_string()
        } else {
            match width {
                Some(width) => item.chars().take(width).collect(),
                None => item.to_string(),
            }
        };
        rprintln!("{symbol} {text}");
    }
    Ok(x)
}
```

Run `devtools::document()` and `devtools::load_all()` to load the functions into
your environment:

``` r
bullet_list("apple", "banana", "cherry")
```

``` output
• apple
• banana
• cherry
```

``` r
print(bullet_list("apple", "banana"), width = 3, symbol = "-")
```

``` output
- app
- ban
```

## See also

- [Working with variable
  bindings](https://cran.r-project.org/doc/manuals/r-devel/R-exts.html#Working-with-variable-bindings-1)
  in Writing R Extensions
- [Default function arguments](../default-args/)
