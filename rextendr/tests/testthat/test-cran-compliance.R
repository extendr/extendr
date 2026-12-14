test_that("vendor_crates() vendors dependencies", {
  skip_on_cran()

  path <- local_package("testpkg")

  expect_error(vendor_crates(path))

  # capture setup messages
  withr::local_options(
    usethis.quiet = FALSE,
    rextendr.extendr_deps = list(`extendr-api` = "*")
  )
  use_extendr(path, quiet = TRUE)

  package_versions <- vendor_crates(path, quiet = TRUE)
  expect_snapshot(cat_file("src", "rust", "vendor-config.toml"))
  expect_identical(names(package_versions), c("crate", "version"))
  expect_true(all(
    c("extendr-api", "extendr-ffi", "extendr-macros") %in%
      package_versions$crate
  ))
  expect_true(all(grepl("^[0-9]+\\.[0-9]+\\.[0-9]+", package_versions$version)))
  expect_true(file.exists(file.path("src", "rust", "vendor.tar.xz")))
})


test_that("rextendr passes CRAN checks", {
  skip_if_not_installed("rcmdcheck")
  skip_on_cran()
  withr::local_options(lifecycle_verbosity = "quiet")

  path <- local_package("testpkg")
  # write the license file to pass R CMD check
  usethis::use_mit_license()
  usethis::use_test("dummy", FALSE)
  use_extendr()
  vendor_crates()
  document()

  res <- rcmdcheck::rcmdcheck(
    env = c("NOT_CRAN" = ""),
    args = c("--no-manual", "--no-tests"),
    libpath = rev(.libPaths())
  )

  # --offline flag should be set
  expect_true(grepl("--offline", res$install_out))
  # -j 2 flag should be set
  expect_true(grepl("-j 2", res$install_out))

  # "Downloading" should not be present
  expect_false(grepl("Downloading", res$install_out))

  expect_length(res$errors, 0)
  expect_length(res$warnings, 0)
})
