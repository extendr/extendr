# find_extendr_crate ----------------------------------------------------------
test_that("find_extendr_crate() returns the path to the Rust crate", {
  path <- local_package("testpkg")
  use_extendr(quiet = TRUE)
  withr::local_dir(withr::local_tempdir())

  rust_dir <- normalizePath(file.path(path, "src", "rust"), winslash = "/")
  found <- normalizePath(find_extendr_crate(path), winslash = "/")

  expect_identical(found, rust_dir)
})

test_that("find_extendr_crate() errors when there is no Rust crate", {
  local_package("testpkg")
  expect_error(find_extendr_crate(), "Could not find Rust crate")
})


test_that("`try_exec_cmd()` returns `NA` when command is not available", {
  expect_true(is.na(try_exec_cmd("invalidcmdname")))
})

test_that("`try_exec_cmd()` returns stdout when command is available", {
  echo <- "This is an echo"
  expect_equal(try_exec_cmd("echo", echo), echo)
})

test_that("`replace_na()` respects type", {
  x <- 1:5
  x[2] <- NA
  expect_error(replace_na(x, "L"))
})

test_that("`replace_na()` replaces with the correct value", {
  x <- 1:5
  x[2] <- NA_integer_
  expect_identical(replace_na(x, -99L), c(1L, -99L, 3L, 4L, 5L))
})

test_that("`local_quiet_cli()` suppresses cli output in the calling function", {
  f <- function(quiet) {
    local_quiet_cli(quiet)
    cli::cli_alert_info("hello")
  }
  expect_message(f(quiet = FALSE))
  expect_no_message(f(quiet = TRUE))
})

test_that("`local_quiet_cli()` suppresses cli output in functions called by the calling function", {
  g <- function() cli::cli_alert_info("hello")
  f <- function(quiet) {
    local_quiet_cli(quiet)
    g()
  }
  expect_message(f(quiet = FALSE))
  expect_no_message(f(quiet = TRUE))
})

test_that("to_toml() writes tables, inline tables, and arrays", {
  toml <- to_toml(
    package = list(name = "pkg", publish = FALSE, version = "0.1.0"),
    lib = list(`crate-type` = array("staticlib", 1)),
    dependencies = list(
      `extendr-api` = list(git = "https://github.com/extendr/extendr"),
      serde = list(version = "1", features = c("derive", "std"))
    ),
    `profile.release` = list(lto = TRUE, `codegen-units` = 1)
  )

  expected <- c(
    "[package]",
    "name = 'pkg'",
    "publish = false",
    "version = '0.1.0'",
    "",
    "[lib]",
    "crate-type = [ 'staticlib' ]",
    "",
    "[dependencies]",
    "extendr-api = { git = 'https://github.com/extendr/extendr' }",
    "serde = { version = '1', features = [ 'derive', 'std' ] }",
    "",
    "[profile.release]",
    "lto = true",
    "codegen-units = 1"
  )
  expect_identical(toml, paste(expected, collapse = "\n"))
})

test_that("to_toml() rejects values it cannot write", {
  expect_error(to_toml(list(a = 1)), "Every TOML table must be named")
  expect_error(
    to_toml(a = list(1)),
    "Every value in a TOML table must be named"
  )
  expect_error(to_toml(a = list(b = NULL)), "cannot be `NULL` or `NA`")
  expect_error(to_toml(a = list(b = NA)), "cannot be `NULL` or `NA`")
  expect_error(to_toml(a = list(b = "it's")), "cannot contain")
  expect_error(to_toml(a = list(b = "a\nb")), "cannot contain")
})
