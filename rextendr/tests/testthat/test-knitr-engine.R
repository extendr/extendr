test_that("eng_extendr() and eng_extendrsrc() skip compilation when eval = FALSE", {
  skip_if_not_installed("knitr")

  options <- knitr::opts_chunk$merge(list(
    code = "not valid rust",
    eval = FALSE
  ))

  expect_identical(eng_extendr(options), "not valid rust")
  expect_identical(eng_extendrsrc(options), "not valid rust")
})

test_that("eng_extendr() evaluates Rust code", {
  skip_if_not_installed("knitr")
  skip_on_cran()

  options <- knitr::opts_chunk$merge(list(
    code = "2 + 2",
    comment = "##",
    eval = TRUE,
    echo = TRUE
  ))
  expect_identical(eng_extendr(options), "2 + 2\n## [1] 4\n")

  options <- knitr::opts_chunk$merge(list(
    code = r"(rprintln!("hello world!");)",
    comment = "##",
    eval = TRUE,
    echo = FALSE
  ))
  expect_identical(eng_extendr(options), "## hello world!\n")
})

test_that("eng_extendrsrc() surfaces cargo errors", {
  skip_if_not_installed("knitr")
  skip_on_cran()

  options <- knitr::opts_chunk$merge(list(
    code = "#[extendr]\nfn add_one(x: &str) -> f64 { x + 1.0 }",
    error = TRUE
  ))
  expect_match(eng_extendrsrc(options), "error[E0369]", fixed = TRUE)

  options$error <- FALSE
  expect_error(eng_extendrsrc(options), class = "system_command_status_error")
})

test_that("eng_extendr() includes preamble chunks when knitted", {
  skip_if_not_installed("knitr")
  skip_on_cran()

  doc <- r"(
```{extendr chunk_x, eval = FALSE}
let _x = 1;
```

```{extendr chunk_y, eval = FALSE}
let _y = 2;
```

```{extendr out, preamble = c("chunk_x", "chunk_y")}
rprintln!("x = {}, y = {}", _x, _y);
```
)"
  knitted <- knitr::knit(text = doc, quiet = TRUE)

  expect_match(knitted, "## x = 1, y = 2", fixed = TRUE)
})

test_that("eng_extendrsrc() defines functions for later R chunks when knitted", {
  skip_if_not_installed("knitr")
  skip_on_cran()

  doc <- r"(
```{extendrsrc engine.opts = list(dependencies = list(`pulldown-cmark` = "0.8"))}
use pulldown_cmark::{Parser, html};

#[extendr]
fn md_to_html(input: &str) -> String {
    let mut output = String::new();
    html::push_html(&mut output, Parser::new(input));
    output
}
```

```{r}
md_to_html("# The story of the fox")
```
)"
  knitted <- knitr::knit(text = doc, quiet = TRUE)

  expect_match(knitted, "<h1>The story of the fox</h1>", fixed = TRUE)
})

test_that("eng_extendrsrc() supports #[extendr(default = )]", {
  skip_if_not_installed("knitr")
  skip_on_cran()

  options <- knitr::opts_chunk$merge(list(
    code = r"(
#[extendr]
fn check_default(#[extendr(default = "NULL")] x: Robj) -> bool {
  x.is_null()
}
)",
    engine.opts = list(use_dev_extendr = TRUE, env = environment())
  ))
  eng_extendrsrc(options)

  expect_true(check_default())
})
