test_that("write_license_note() validates its arguments", {
  expect_error(
    write_license_note(path = NULL),
    "`path` must be a single string"
  )
  expect_error(
    write_license_note(force = "yup"),
    "`force` must be `TRUE` or `FALSE`"
  )
})

test_that("write_license_note() errors without a Cargo manifest", {
  local_package("testpkg")
  dir.create(file.path("src", "rust"), recursive = TRUE)

  expect_error(write_license_note(quiet = TRUE))
})

# resolving dependency metadata requires a network connection
test_that("write_license_note() lists the Rust dependencies", {
  skip_on_cran()
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  write_license_note(quiet = TRUE)
  note <- brio::read_file("LICENSE.note")

  expected <- c(
    "contains the following Rust crates",
    "Name:        extendr-api",
    "Name:        extendr-ffi",
    "Name:        extendr-macros"
  )
  expect_all_true(stringi::stri_detect_fixed(note, expected))
  expect_no_match(note, "Name:        testpkg", fixed = TRUE)
})

test_that("write_license_note() keeps an existing file when force = FALSE", {
  skip_on_cran()
  local_package("testpkg")
  use_extendr(quiet = TRUE)
  brio::write_lines("old", "LICENSE.note")

  expect_message(write_license_note(force = FALSE), "already exists")
  expect_identical(brio::read_lines("LICENSE.note"), "old")
})
