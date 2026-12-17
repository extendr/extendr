test_that("use_msrv() sets SystemRequirements in DESCRIPTION", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  use_msrv("1.70", overwrite = TRUE, quiet = TRUE)

  expected <- as.character(glue::glue(SYSREQ, msrv = "1.70"))
  expect_identical(desc::desc_get_field("SystemRequirements"), expected)
})

test_that("use_msrv() keeps a custom SystemRequirements when overwrite = FALSE", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)
  use_msrv("1.70", overwrite = TRUE, quiet = TRUE)

  expect_message(use_msrv("1.65"), "SystemRequirements already set")

  expected <- as.character(glue::glue(SYSREQ, msrv = "1.70"))
  expect_identical(desc::desc_get_field("SystemRequirements"), expected)
})

test_that("use_msrv() rejects invalid versions and paths", {
  path <- local_package("testpkg")
  use_extendr(quiet = TRUE)

  expect_error(use_msrv("adksfghu", quiet = TRUE), "Invalid version provided")
  expect_error(use_msrv("1.70", path = file.path(path, "doesntexist")))
})
