test_that("create_extendr_package() builds an extendr package", {
  path <- file.path(withr::local_tempdir(), "extendrtest")

  create_extendr_package(
    path,
    roxygen = TRUE,
    check_name = FALSE,
    crate_name = "extendrtest",
    lib_name = "extendrtest",
    edition = "2021"
  )

  expected_files <- c(
    "DESCRIPTION",
    "extendrtest.Rproj",
    "NAMESPACE",
    map_chr(.scaffold, glue::glue, pkg_name = "extendrtest")
  )

  expect_all_true(file.exists(file.path(path, expected_files)))
})
