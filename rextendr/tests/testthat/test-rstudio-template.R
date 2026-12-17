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
    "configure",
    "configure.win",
    "DESCRIPTION",
    "extendrtest.Rproj",
    "NAMESPACE",
    "R/extendr-wrappers.R",
    "src/entrypoint.c",
    "src/extendrtest-win.def",
    "src/Makevars.in",
    "src/Makevars.win.in",
    "src/rust/Cargo.toml",
    "src/rust/src/lib.rs",
    "tools/msrv.R"
  )
  expect_all_true(file.exists(file.path(path, expected_files)))
})
