# argument checks -----------------------------------------------------------
test_that("rust_source() requires exactly one of file or code", {
  expect_error(rust_source(), "must be non-null")
  expect_error(rust_source(file = "lib.rs", code = "fn f() {}"), "not both")
})

test_that("rust_source() rejects options passed through both opts and ...", {
  opts <- extendr_options()
  expect_error(rust_source(code = "fn f() {}", opts = opts, profile = "dev"))
})

test_that("rust_source() requires opts to be an extendr_opts list", {
  expect_error(rust_source(code = "fn f() {}", opts = list()), "extendr_opts")
})

test_that("rust_source() rejects misplaced #[extendr] attributes", {
  code <- "#[extendr]\nlet x = 1;"
  expect_error(rust_source(code = code), "invalid attribute macros")
})

test_that("rust_source() rejects unbalanced block comments", {
  expect_error(rust_source(code = "/* fn f() {}"), "Malformed comments")
  expect_error(rust_source(code = "*/ fn f() {} /*"), "Malformed comments")
})

# compilation ---------------------------------------------------------------
test_that("rust_source() compiles and loads Rust code", {
  skip_on_cran()

  code <- r"(
    #[extendr]
    fn hello() -> &'static str { "hello" }

    #[extendr]
    fn add(a: i64, b: i64) -> i64 { a + b }

    #[extendr]
    fn say_nothing() {}
  )"
  rust_source(code = code, quiet = TRUE)

  expect_identical(hello(), "hello")
  expect_identical(add(14, 23), 37)
  expect_null(say_nothing())
})

test_that("rust_source() ignores #[extendr] inside comments", {
  skip_on_cran()

  code <- r"(
    // #[extendr]
    /* #[extendr]
       fn commented() {} */
    #[extendr]
    fn uncommented() -> i32 { 1i32 }
  )"
  rust_source(code = code, quiet = TRUE)

  expect_identical(uncommented(), 1L)
  expect_false(exists("commented"))
})

test_that("rust_source() compiles code without extendr attributes", {
  skip_on_cran()
  expect_no_error(rust_source(code = "fn f() {}", quiet = TRUE))
  expect_false(exists("f"))
})

test_that("rust_source() compiles a Rust file", {
  skip_on_cran()

  code <- r"(
    use extendr_api::prelude::*;

    #[extendr]
    fn from_file() -> i32 { 42i32 }

    extendr_module! {
      mod test_module;
      fn from_file;
    }
  )"
  file <- withr::local_tempfile(fileext = ".rs")
  brio::write_lines(code, file)

  rust_source(file, module_name = "test_module", quiet = TRUE)
  # rebuilding the same file must load a new library
  rust_source(file, module_name = "test_module", quiet = TRUE)

  expect_identical(from_file(), 42L)
})

# library names include a path hash and counter, so they don't collide on load
test_that("rust_source() compiles Rust files with identical names", {
  skip_on_cran()

  code <- r"(
    use extendr_api::prelude::*;

    #[extendr]
    fn from_file_{i}() -> i32 {{ {i}i32 }}

    extendr_module! {{
      mod test_module;
      fn from_file_{i};
    }}
  )"
  dirs <- c(withr::local_tempdir(), withr::local_tempdir())
  files <- file.path(dirs, "lib.rs")

  for (i in 1:2) {
    brio::write_lines(glue::glue(code), files[i])
    rust_source(files[i], module_name = "test_module", quiet = TRUE)
  }

  expect_identical(from_file_1(), 1L)
  expect_identical(from_file_2(), 2L)
})

test_that("rust_source() overrides functions with the same name", {
  skip_on_cran()

  code_a <- r"(
    #[extendr]
    fn fn_1() -> i32 { 1i32 }

    #[extendr]
    fn fn_2() -> i32 { 2i32 }
  )"

  code_b <- r"(
    #[extendr]
    fn fn_2() -> i32 { 20i32 }

    #[extendr]
    fn fn_3() -> i32 { 30i32 }
  )"

  rust_source(code = code_a, quiet = TRUE)
  rust_source(code = code_b, quiet = TRUE)

  # earlier libraries stay loaded, so fn_1 survives while fn_2 is replaced
  expect_identical(fn_1(), 1L)
  expect_identical(fn_2(), 20L)
  expect_identical(fn_3(), 30L)
})

test_that("rust_source() shows cargo warnings unless quiet = TRUE", {
  skip_on_cran()

  code <- r"(
    #[extendr]
    fn unused_var() {
      let x = 1;
    }
  )"

  expect_message(rust_source(code = code), "unused variable")
  expect_no_message(rust_source(code = code, quiet = TRUE))
})

# features ------------------------------------------------------------------
test_that("rust_function() compiles with the either feature", {
  skip_on_cran()

  code <- r"(
    fn type_aware_sum(input: Either<Integers, Doubles>) -> Either<Rint, Rfloat> {
      match input {
        Either::Left(left) => Either::Left(left.iter().sum()),
        Either::Right(right) => Either::Right(right.iter().sum())
      }
    }
  )"
  rust_function(code, features = "either", quiet = TRUE)

  expect_identical(type_aware_sum(1:5), 15L)
  expect_identical(type_aware_sum(as.double(1:5)), 15)
})

test_that("rust_function() compiles with the ndarray feature", {
  skip_on_cran()

  code <- r"(
    fn matrix_sum(input: ndarray::ArrayView2<Rfloat>) -> Rfloat { input.iter().sum() }
  )"
  data <- matrix(runif(100L), 25L)

  rust_function(code, features = "ndarray", quiet = TRUE)

  expect_equal(matrix_sum(data), sum(data))
})

test_that("rust_function() merges features into existing extendr-api features", {
  skip_on_cran()

  extendr_api <- getOption("rextendr.extendr_deps")[["extendr-api"]]
  extendr_api[["features"]] <- array("either")
  extendr_deps <- list(`extendr-api` = extendr_api)

  code <- r"(
    fn matrix_sum_either(input: ndarray::ArrayView2<Rfloat>) -> Either<Rint, Rfloat> {
      Either::Right(input.iter().sum())
    }
  )"
  data <- matrix(runif(100L), 25L)

  rust_function(
    code,
    features = "ndarray",
    extendr_deps = extendr_deps,
    quiet = TRUE
  )

  expect_equal(matrix_sum_either(data), sum(data))
})
