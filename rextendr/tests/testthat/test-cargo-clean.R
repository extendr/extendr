test_that("clean() validates its arguments", {
  expect_error(clean(1L), "`path` must be a single string")
  expect_error(clean(echo = NULL), "`echo` must be `TRUE` or `FALSE`")
})

test_that("clean() errors when there is no target directory", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)
  expect_error(clean(echo = FALSE), "Could not clean binaries")
})

test_that("clean() removes the target directory and compiled library", {
  skip_on_cran()
  local_package("testpkg")
  use_extendr(quiet = TRUE)
  pkgbuild::compile_dll(quiet = TRUE)

  expect_true(dir.exists(file.path("src", "rust", "target")))
  expect_length(dir("src", pattern = "^testpkg\\."), 1)

  clean(echo = FALSE)

  expect_false(dir.exists(file.path("src", "rust", "target")))
  expect_length(dir("src", pattern = "^testpkg\\."), 0)
  expect_error(clean(echo = FALSE), "Could not clean binaries")
})
