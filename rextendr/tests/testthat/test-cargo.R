# argument checks -----------------------------------------------------------
test_that("cargo() validates its arguments", {
  expect_error(
    cargo(1L),
    "`args` must be a character vector"
  )
  expect_error(
    cargo("version", wd = 1L),
    "`wd` must be a single string"
  )
  expect_error(
    cargo("version", echo = NULL),
    "`echo` must be `TRUE` or `FALSE`"
  )
  expect_error(
    cargo("version", env = 1L),
    "`env` must be a character vector"
  )
})

test_that("cargo() errors when no Rust crate is found", {
  local_package("testpkg")
  expect_error(cargo("version"), "Could not find Rust crate")
})

# running cargo -------------------------------------------------------------
test_that("cargo() runs in the given working directory", {
  out <- cargo("version", wd = withr::local_tempdir(), echo = FALSE)
  expect_identical(out[["status"]], 0L)
  expect_match(out[["stdout"]], "^cargo ")
})

test_that("cargo() runs in the package's Rust crate by default", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  metadata <- cargo(
    c("metadata", "--format-version=1", "--no-deps"),
    parse_json = TRUE,
    echo = FALSE
  )

  expect_identical(metadata[["packages"]][["name"]], "testpkg")
})

test_that("cargo() respects error_on_status", {
  tmp <- withr::local_tempdir()
  expect_error(cargo("not-a-command", wd = tmp, echo = FALSE))

  out <- cargo("not-a-command", wd = tmp, echo = FALSE, error_on_status = FALSE)
  expect_false(out[["status"]] == 0L)
})

test_that("cargo() errors when stdout is not JSON", {
  expect_error(
    cargo(
      "version",
      wd = withr::local_tempdir(),
      echo = FALSE,
      parse_json = TRUE
    ),
    "Failed to parse `stdout` as json"
  )
})
