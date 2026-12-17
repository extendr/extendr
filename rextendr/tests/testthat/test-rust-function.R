# argument checks -----------------------------------------------------------
test_that("rust_function() rejects invalid extendr_fn_options", {
  expect_error(
    rust_function("fn f() {}", extendr_fn_options = list(TRUE)),
    "must be a named list"
  )
  expect_error(
    rust_function("fn f() {}", extendr_fn_options = list(use_rng = NULL)),
    "must be `TRUE` or `FALSE`, not `NULL`"
  )
  expect_error(
    rust_function("fn f() {}", extendr_fn_options = list(use_rng = 42L)),
    "must be `TRUE` or `FALSE`, not the number 42"
  )
  expect_error(
    rust_function("fn f() {}", extendr_fn_options = list(unknown = TRUE)),
    "unknown `extendr` function option"
  )
})

# compilation ---------------------------------------------------------------
test_that("rust_function() compiles a single function", {
  skip_on_cran()
  rust_function("fn add_f64(a: f64, b: f64) -> f64 { a + b }", quiet = TRUE)
  expect_identical(add_f64(2.5, 4.5), 7)
})

test_that("rust_function() supports r# prefixed names", {
  skip_on_cran()
  rust_function(r"(fn r#true() -> &'static str { "raw" })", quiet = TRUE)
  expect_identical(true(), "raw")
})

test_that("rust_function() applies r_name option", {
  skip_on_cran()
  rust_function(
    "fn original() -> i32 { 1i32 }",
    extendr_fn_options = list(r_name = "renamed"),
    quiet = TRUE
  )
  expect_identical(renamed(), 1L)
})

test_that("rust_function() does not emit messages when quiet = TRUE", {
  skip_on_cran()
  expect_no_message(rust_function("fn f() {}", quiet = TRUE))
})
