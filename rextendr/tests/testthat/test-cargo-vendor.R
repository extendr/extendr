test_that("vendor_crates() errors when no Rust crate is found", {
  local_package("testpkg")
  expect_error(vendor_crates(quiet = TRUE), "Could not find Rust crate")
})

test_that("vendor_crates() vendors dependencies", {
  skip_on_cran()
  withr::local_options(rextendr.extendr_deps = list(`extendr-api` = "*"))
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  vendored <- vendor_crates(quiet = TRUE)

  expect_true(file.exists(file.path("src", "rust", "vendor.tar.xz")))
  expect_true(dir.exists(file.path("src", "rust", "vendor")))

  expect_named(vendored, c("crate", "version"))
  expect_contains(
    vendored[["crate"]],
    c("extendr-api", "extendr-ffi", "extendr-macros")
  )
  expect_all_true(grepl("^[0-9]+\\.[0-9]+\\.[0-9]+", vendored[["version"]]))

  # inspect content
  vendor_config <- brio::read_lines(file.path(
    "src",
    "rust",
    "vendor-config.toml"
  ))

  expect_contains(
    vendor_config,
    c(
      "[source.crates-io]",
      'replace-with = "vendored-sources"',
      "[source.vendored-sources]",
      'directory = "vendor"'
    )
  )
})

test_that("vendor_crates() removes the vendor directory when clean = TRUE", {
  skip_on_cran()
  withr::local_options(rextendr.extendr_deps = list(`extendr-api` = "*"))
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  vendor_crates(quiet = TRUE, clean = TRUE)

  expect_true(file.exists(file.path("src", "rust", "vendor.tar.xz")))
  expect_false(dir.exists(file.path("src", "rust", "vendor")))
})
