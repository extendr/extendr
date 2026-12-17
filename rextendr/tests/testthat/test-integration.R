# Integration tests: scaffold, build, document, and check whole extendr packages

# devtools::document() -----------------------------------------------------
test_that("devtools::document() builds the library and generates wrappers", {
  skip_if_not_installed("devtools")
  skip_on_cran()

  local_package("testpkg")
  use_extendr(quiet = TRUE)
  devtools::document(quiet = TRUE)

  lib_file <- file.path("src", paste0("testpkg", .Platform$dynlib.ext))
  wrappers <- brio::read_file(file.path("R", "extendr-wrappers.R"))

  expect_true(file.exists(lib_file))
  expect_match(
    wrappers,
    "@useDynLib testpkg, .registration = TRUE",
    fixed = TRUE
  )
  expect_match(wrappers, "hello <- function(name)", fixed = TRUE)
})

test_that("devtools::document() builds a functioning extendr package", {
  skip_if_not_installed("devtools")
  skip_on_cran()

  local_package("testpkg")
  use_extendr(quiet = TRUE)
  devtools::document(quiet = TRUE)
  devtools::load_all(quiet = TRUE)

  expect_identical(hello("world"), "Hello world!")
})

test_that("devtools::document() picks up new Rust functions", {
  skip_if_not_installed("devtools")
  skip_on_cran()

  local_package("testpkg")
  use_extendr(quiet = TRUE)
  devtools::document(quiet = TRUE)

  code <- r"(
    use extendr_api::prelude::*;

    /// @export
    #[extendr]
    fn hello(name: String) -> String { format!("Hello {name}!") }

    /// @export
    #[extendr]
    fn add(a: i32, b: i32) -> i32 { a + b }

    extendr_module! {
      mod testpkg;
      fn hello;
      fn add;
    }
  )"
  brio::write_lines(code, file.path("src", "rust", "src", "lib.rs"))
  devtools::document(quiet = TRUE)
  devtools::load_all(quiet = TRUE)

  wrappers <- brio::read_file(file.path("R", "extendr-wrappers.R"))

  expect_match(wrappers, "add <- function(a, b)", fixed = TRUE)
  expect_identical(add(1L, 2L), 3L)
})

test_that("devtools::document() works for paths with spaces", {
  skip_if_not_installed("devtools")
  skip_on_cran()

  local_package("with spaces/testpkg")
  use_extendr(quiet = TRUE)
  devtools::document(quiet = TRUE)

  lib_file <- file.path("src", paste0("testpkg", .Platform$dynlib.ext))
  expect_true(file.exists(lib_file))
})

test_that("devtools::document() does not re-compile an unchanged crate", {
  skip_if_not_installed("devtools")
  skip_on_cran()

  local_package("testpkg")
  use_extendr(quiet = TRUE)
  devtools::document(quiet = TRUE)

  static_lib <- list.files(
    file.path("src", "rust", "target"),
    pattern = "^libtestpkg\\.a$",
    recursive = TRUE,
    full.names = TRUE
  )
  before <- file.mtime(static_lib)

  # make pkgbuild think the package needs rebuilding
  lib_file <- file.path("src", paste0("testpkg", .Platform$dynlib.ext))
  Sys.setFileTime(lib_file, Sys.time() - 3600)
  devtools::document(quiet = TRUE)

  expect_length(static_lib, 1)
  expect_identical(file.mtime(static_lib), before)
})

# CRAN compliance -----------------------------------------------------------
test_that("use_extendr() builds a package that passes R CMD check for CRAN", {
  skip_if_not_installed("devtools")
  skip_if_not_installed("rcmdcheck")
  skip_on_cran()

  local_package("testpkg")
  use_extendr()

  usethis::use_mit_license()
  usethis::use_test("dummy", FALSE)

  vendor_crates()
  devtools::document()

  res <- rcmdcheck::rcmdcheck(
    args = c("--as-cran", "--no-manual", "--no-tests"),
    libpath = rev(.libPaths()),
    env = c(NOT_CRAN = "", `_R_CHECK_CRAN_INCOMING_REMOTE_` = "false")
  )

  # vendored crates are built offline with two jobs
  expect_match(res[["install_out"]], "--offline", fixed = TRUE)
  expect_match(res[["install_out"]], "-j 2", fixed = TRUE)
  expect_no_match(res[["install_out"]], "Downloading", fixed = TRUE)
  expect_length(res[["errors"]], 0)
  expect_length(res[["warnings"]], 0)
})
