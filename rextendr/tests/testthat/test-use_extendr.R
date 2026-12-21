scaffold_files <- c(
  "cleanup",
  "cleanup.win",
  "configure",
  "configure.win",
  "R/extendr-wrappers.R",
  "src/.gitignore",
  "src/entrypoint.c",
  "src/Makevars.in",
  "src/Makevars.win.in",
  "src/testpkg-win.def",
  "src/rust/Cargo.toml",
  "src/rust/src/lib.rs",
  "tools/config.R",
  "tools/document.R",
  "tools/msrv.R"
)

# use-extendr ------------------------------------------------------------
test_that("use_extendr() builds scaffolding", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)
  expect_all_true(file.exists(scaffold_files))
})

test_that("use_extendr() writes Cargo.toml", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  manifest <- read_cargo_metadata()[["packages"]]
  dependency <- manifest[["dependencies"]][[1]]
  target <- manifest[["targets"]][[1]]

  expect_identical(manifest[["name"]], "testpkg")
  expect_identical(manifest[["edition"]], "2021")
  expect_identical(manifest[["rust_version"]], "1.65")
  expect_identical(target[["name"]], "testpkg")
  expect_identical(target[["crate_types"]][[1]], "staticlib")
  expect_identical(dependency[["name"]], "extendr-api")
})

test_that("use_extendr() updates DESCRIPTION", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  D <- desc::desc()
  deps <- D$get_deps()

  expected_rextendr <- as.character(utils::packageVersion("rextendr"))
  expected_sysreq <- "Cargo (Rust's package manager), rustc >= 1.65.0, xz"

  # fields are added
  expect_all_true(D$has_fields(c(
    "Config/rextendr/version",
    "SystemRequirements"
  )))
  expect_true(D$has_dep("R", "Depends"))

  # fields have right values
  expect_identical(D$get_field("Config/rextendr/version"), expected_rextendr)
  expect_identical(D$get_field("SystemRequirements"), expected_sysreq)
  expect_identical(deps$version[deps$package == "R"], ">= 4.2")
})

test_that("use_extendr() writes Makevars templates that link the Rust static library", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  # windows
  makevars_win <- brio::read_lines(file.path("src", "Makevars.win.in"))
  observed <- makevars_win[startsWith(makevars_win, "PKG_LIBS")]
  expected <- "PKG_LIBS = -L$(LIBDIR) -ltestpkg -lws2_32 -ladvapi32 -luserenv -lbcrypt -lntdll -lsynchronization"
  expect_identical(observed, expected)

  # not-windows
  makevars <- brio::read_lines(file.path("src", "Makevars.in"))
  observed <- makevars[startsWith(makevars, "PKG_LIBS")]
  expected <- "PKG_LIBS = -L$(LIBDIR) -ltestpkg"
  expect_identical(observed, expected)
})

test_that("use_extendr() writes package, module, crate, and library names to the right files", {
  local_package("test.pkg")
  use_extendr(crate_name = "test_crate", lib_name = "test_lib", quiet = TRUE)

  # fmt: skip
  expected <- c(
    "R/extendr-wrappers.R" = "@useDynLib test.pkg,",
    "src/entrypoint.c"     = "R_init_test_pkg_extendr",
    "src/test.pkg-win.def" = "R_init_test_pkg",
    "src/rust/src/lib.rs"  = "mod test_pkg;",
    "tools/document.R"     = "wrap__make_test_pkg_wrappers",
    "src/rust/Cargo.toml"  = "name = 'test_crate'",
    "src/rust/Cargo.toml"  = "name = 'test_lib'",
    "src/Makevars.in"      = "libtest_lib.a",
    "src/Makevars.in"      = "-ltest_lib",
    "src/Makevars.win.in"  = "libtest_lib.a",
    "src/Makevars.win.in"  = "-ltest_lib"
  )
  observed <- map_chr(names(expected), brio::read_file)

  expect_all_true(stringi::stri_detect_fixed(observed, expected))
})

test_that("use_extendr() preserves capital letters in the package name", {
  local_package("TestPkg")
  use_extendr(quiet = TRUE)

  # fmt: skip
  expected <- c(
    "R/extendr-wrappers.R" = "@useDynLib TestPkg,",
    "src/entrypoint.c"     = "R_init_TestPkg_extendr",
    "src/TestPkg-win.def"  = "R_init_TestPkg",
    "src/rust/src/lib.rs"  = "mod TestPkg;",
    "tools/document.R"     = "wrap__make_TestPkg_wrappers",
    "src/rust/Cargo.toml"  = "name = 'TestPkg'",
    "src/Makevars.in"      = "-lTestPkg",
    "src/Makevars.win.in"  = "-lTestPkg"
  )
  observed <- map_chr(names(expected), brio::read_file)

  expect_all_true(stringi::stri_detect_fixed(observed, expected))
})

test_that("use_extendr() does not allow invalid rust names", {
  skip_on_cran()
  local_package("testPackage")
  expect_rextendr_error(use_extendr(crate_name = "22unsupported"))
  expect_rextendr_error(use_extendr(lib_name = "@unsupported"))
})

test_that("use_extendr() updates .Rbuildignore and .gitignore", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  build_ignore <- c(
    "^src/\\.cargo$",
    "^src/rust/vendor$",
    "^src/rust/target$",
    "^src/Makevars$",
    "^src/Makevars\\.win$"
  )
  git_ignore <- c("src/rust/vendor", "src/Makevars", "src/Makevars.win")

  expect_contains(brio::read_lines(".Rbuildignore"), build_ignore)
  expect_contains(brio::read_lines(".gitignore"), git_ignore)
})

test_that("use_extendr() overwrites all files but the wrappers when overwrite = TRUE", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  walk(scaffold_files, function(path) brio::write_lines("modified", path))
  use_extendr(overwrite = TRUE, quiet = TRUE)

  is_modified <- map_lgl(scaffold_files, function(path) {
    identical(brio::read_lines(path), "modified")
  })

  expect_identical(scaffold_files[is_modified], "R/extendr-wrappers.R")
})

# this is equivalent to overwrite = NULL in non-interactive sessions
test_that("use_extendr() keeps existing files when overwrite = FALSE", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  walk(scaffold_files, function(path) brio::write_lines("modified", path))
  use_extendr(overwrite = FALSE, quiet = TRUE)

  is_modified <- map_lgl(scaffold_files, function(path) {
    identical(brio::read_lines(path), "modified")
  })

  expect_all_true(is_modified)
})

test_that("use_extendr() keeps existing DESCRIPTION fields when overwrite = FALSE", {
  local_package("testpkg")

  D <- desc::desc()
  # D$set("Config/rextendr/version" = "0.0.0")
  D$set("SystemRequirements" = "testreq")
  # D$set_dep("R", "Depends", ">= 4.0")
  D$write()

  use_extendr(overwrite = FALSE, quiet = TRUE)
  D <- desc::desc()
  # deps <- D$get_deps()

  # expect_identical(D$get_field("Config/rextendr/version"), "0.0.0")
  expect_identical(D$get_field("SystemRequirements"), "testreq")
  # expect_identical(deps$version[deps$package == "R"], ">= 4.0")
})

test_that("use_extendr() overwrites crate and library names when overwrite = TRUE", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)
  use_extendr(
    crate_name = "foo",
    lib_name = "bar",
    overwrite = TRUE,
    quiet = TRUE
  )

  manifest <- read_cargo_metadata()[["packages"]]

  expect_identical(manifest[["name"]], "foo")
  expect_identical(manifest[["targets"]][[1]][["name"]], "bar")
})

test_that("use_extendr() is silent when quiet = TRUE", {
  local_package("testpkg")
  expect_no_message(use_extendr(quiet = TRUE))
})

test_that("use_extendr() creates R/ when it is missing", {
  path <- withr::local_tempdir(pattern = "testpkg")
  usethis::local_project(path, force = TRUE, quiet = TRUE)
  usethis::use_description(check_name = FALSE)
  use_extendr(quiet = TRUE)
  expect_true(file.exists("R/extendr-wrappers.R"))
})

test_that("use_extendr() writes to path, not the working directory", {
  path <- local_package("testpkg")
  withr::local_dir(withr::local_tempdir())
  use_extendr(path = path, quiet = TRUE)
  expect_true(file.exists(file.path(path, "src", "entrypoint.c")))
  expect_false(dir.exists("src"))
})

# use-rextendr-template --------------------------------------------------
test_that("use_rextendr_template() overwrites existing files when overwrite = TRUE", {
  local_package("testpkg")
  dir.create("src")
  save_as <- file.path("src", "Makevars.in")
  brio::write_lines("old", save_as)

  use_rextendr_template(
    "Makevars.in",
    save_as = save_as,
    data = list(lib_name = "new"),
    overwrite = TRUE
  )

  expect_match(brio::read_file(save_as), "-lnew", fixed = TRUE)
})

test_that("use_rextendr_template() keeps existing files when overwrite = FALSE", {
  local_package("testpkg")
  dir.create("src")
  save_as <- file.path("src", "Makevars.in")
  brio::write_lines("old", save_as)

  expect_message(
    use_rextendr_template(
      "Makevars.in",
      save_as = save_as,
      data = list(lib_name = "new"),
      overwrite = FALSE
    ),
    "already exists"
  )
  expect_identical(brio::read_lines(save_as), "old")
})

test_that("use_rextendr_template() keeps existing files when overwrite = NULL in non-interactive sessions", {
  local_package("testpkg")
  dir.create("src")
  save_as <- file.path("src", "Makevars.in")
  brio::write_lines("old", save_as)

  use_rextendr_template(
    "Makevars.in",
    save_as = save_as,
    data = list(lib_name = "new"),
    overwrite = NULL
  )

  expect_identical(brio::read_lines(save_as), "old")
})

# integration tests ------------------------------------------------------
test_that("use_extendr() builds a working package when package, crate, and library names differ", {
  skip_if_not_installed("devtools")
  skip_on_cran()
  skip_if_cargo_unavailable()

  local_package("test.pkg")
  use_extendr(crate_name = "test_crate", lib_name = "test_lib", quiet = TRUE)
  devtools::document(quiet = TRUE)
  devtools::load_all(quiet = TRUE)

  expect_identical(hello("world"), "Hello world!")
})

test_that("`use_extendr()` passes R CMD check", {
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

  # store results
  res <- rcmdcheck::rcmdcheck(
    args = c("--no-manual", "--no-tests"),
    libpath = rev(.libPaths())
  )

  # check the output
  expect_length(res$errors, 0)
  expect_length(res$warnings, 0)
})
