test_that("use_extendr_badge() adds the extendr badge to README", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)
  usethis::use_readme_md(open = FALSE)

  use_extendr_badge()

  expect_match(
    brio::read_file("README.md"),
    "https://img.shields.io/badge/extendr-",
    fixed = TRUE
  )
})

test_that("use_extendr_badge() errors without an extendr-api dependency", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)
  cargo_toml <- file.path("src", "rust", "Cargo.toml")
  manifest <- brio::read_lines(cargo_toml)
  brio::write_lines(manifest[!startsWith(manifest, "extendr-api")], cargo_toml)

  expect_error(use_extendr_badge(), "Unable to determine version")
})
