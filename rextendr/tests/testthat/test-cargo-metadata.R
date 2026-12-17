test_that("read_cargo_metadata() returns metadata for the package crate", {
  path <- local_package("testpkg")
  use_extendr(quiet = TRUE)

  metadata <- read_cargo_metadata()
  package <- metadata[["packages"]]
  workspace_root <- normalizePath(metadata[["workspace_root"]], winslash = "/")
  rust_dir <- normalizePath(file.path(path, "src", "rust"), winslash = "/")

  expect_type(metadata, "list")
  expect_identical(package[["name"]], "testpkg")
  expect_identical(package[["version"]], "0.1.0")
  expect_identical(package[["dependencies"]][[1]][["name"]], "extendr-api")
  expect_identical(workspace_root, rust_dir)
  expect_null(metadata[["resolve"]])
})

# resolving dependencies requires a network connection
test_that("read_cargo_metadata() resolves dependencies when asked", {
  skip_on_cran()
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  metadata <- read_cargo_metadata(dependencies = TRUE)

  expect_contains(metadata[["packages"]][["name"]], "extendr-api")
  expect_false(is.null(metadata[["resolve"]]))
})
