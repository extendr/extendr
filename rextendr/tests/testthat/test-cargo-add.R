# argument checks -----------------------------------------------------------
test_that("use_crate() rejects git and version together", {
  expect_error(
    use_crate(
      "serde",
      git = "https://github.com/serde-rs/serde",
      version = "1"
    ),
    "Cannot specify a git URL"
  )
})

# adding dependencies -------------------------------------------------------
test_that("use_crate() adds a dependency with version and features", {
  skip_on_cran()
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  use_crate("serde", features = "derive", version = "1.0.1", echo = FALSE)

  dependencies <- read_cargo_metadata()[["packages"]][["dependencies"]][[1]]
  serde <- dependencies[dependencies[["name"]] == "serde", ]

  expect_identical(serde[["req"]], "^1.0.1")
  expect_identical(serde[["features"]][[1]], "derive")
})

test_that("use_crate() adds an optional dependency", {
  skip_on_cran()
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  use_crate("serde", optional = TRUE, echo = FALSE)

  dependencies <- read_cargo_metadata()[["packages"]][["dependencies"]][[1]]
  serde <- dependencies[dependencies[["name"]] == "serde", ]

  expect_true(serde[["optional"]])
})

test_that("use_crate() adds a dependency from git", {
  skip_on_cran()
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  use_crate("serde", git = "https://github.com/serde-rs/serde", echo = FALSE)

  dependencies <- read_cargo_metadata()[["packages"]][["dependencies"]][[1]]
  serde <- dependencies[dependencies[["name"]] == "serde", ]

  expect_identical(serde[["source"]], "git+https://github.com/serde-rs/serde")
})
