test_that("update_scaffold() overwrites modified scaffolding files", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  managed <- .scaffold |>
    discard(names(.scaffold) %in% .scaffold_user_owned) |>
    map_chr(glue::glue, pkg_name = "testpkg")

  original <- map_chr(managed, brio::read_file)
  walk(managed, function(path) brio::write_lines("modified", path))

  update_scaffold(quiet = TRUE)

  for (file in names(managed)) {
    managed[[file]] |>
      brio::read_file() |>
      expect_identical(original[[file]], label = file)
  }
})

test_that("update_scaffold() leaves user-owned files untouched", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  user_owned <- .scaffold[.scaffold_user_owned]
  walk(user_owned, function(path) brio::write_lines("modified", path))
  update_scaffold(quiet = TRUE)

  for (path in user_owned) {
    expect_identical(brio::read_lines(path), "modified", label = path)
  }
})

test_that("update_scaffold() substitutes lib_name correctly", {
  skip_on_cran()

  withr::local_options(
    rextendr.extendr_deps = list(`extendr-api` = "*")
  )

  path <- local_package("testpkg")
  use_extendr(quiet = TRUE)
  update_scaffold(lib_name = "mylib", quiet = TRUE)

  makevars <- brio::read_file(file.path("src", "Makevars.in"))
  expect_true(grepl("mylib", makevars))

  makevars_win <- brio::read_file(file.path("src", "Makevars.win.in"))
  expect_true(grepl("mylib", makevars_win))
})
