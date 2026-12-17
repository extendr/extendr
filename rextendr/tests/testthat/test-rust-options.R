test_that("extendr_options() rejects unknown or malformed features", {
  expect_error(extendr_options(features = "unknown"), "must be one of")
  expect_error(extendr_options(features = 1:10), "must be a character vector")
  expect_error(extendr_options(features = list()), "must be a character vector")
})

test_that("extendr_options() requires extendr-api when features are set", {
  expect_error(
    extendr_options(features = "ndarray", extendr_deps = list()),
    "should contain a reference to `extendr-api`"
  )
})

test_that("extendr_options() respects rextendr options", {
  skip_on_cran()

  withr::with_options(
    list(rextendr.toolchain = "non-existent-toolchain"),
    expect_error(rust_function("fn f() {}", quiet = TRUE))
  )
  withr::with_options(
    list(rextendr.patch.crates_io = list(`extendr-api` = "-1")),
    expect_error(rust_function("fn f() {}", quiet = TRUE))
  )
  withr::with_options(
    list(rextendr.extendr_deps = list(`extendr-api` = "-1")),
    expect_error(rust_function("fn f() {}", quiet = TRUE))
  )
})

test_that("extendr_options() uses dev dependencies when use_dev_extendr = TRUE", {
  release <- list(`extendr-api` = "*")
  dev <- list(`extendr-api` = list(git = "https://github.com/extendr/extendr"))
  withr::local_options(
    rextendr.extendr_deps = release,
    rextendr.extendr_dev_deps = dev
  )

  release_opts <- extendr_options(features = "either")
  dev_opts <- extendr_options(features = "either", use_dev_extendr = TRUE)

  expect_identical(release_opts[["extendr_deps"]], release)
  expect_identical(dev_opts[["extendr_deps"]], dev)
})
