# use_extendr ------------------------------------------------------------
test_that("use_extendr() builds scaffolding", {
  path <- local_package("testpkg")
  use_extendr(quiet = TRUE)
  files <- map_chr(SCAFFOLD, glue::glue, pkg_name = "testpkg")
  expect_true(all(file.exists(files)))
})

test_that("use_extendr() writes valid Cargo.toml", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  manifest <- read_cargo_metadata()[["packages"]]
  target <- manifest[["targets"]][[1]]
  dependency <- manifest[["dependencies"]][[1]]
  dependency_path <- normalizePath(dependency[["path"]], winslash = "/")
  extendr_api_path <- getOption("rextendr.extendr_deps")[["extendr-api"]][[
    "path"
  ]]

  expect_identical(manifest[["name"]], "testpkg")
  expect_identical(manifest[["edition"]], RUST_EDITION)
  expect_identical(manifest[["rust_version"]], MSRV)
  expect_identical(target[["name"]], "testpkg")
  expect_identical(target[["crate_types"]][[1]], "staticlib")
  expect_identical(dependency[["name"]], "extendr-api")
  expect_identical(dependency_path, extendr_api_path)
})

test_that("use_extendr() updates DESCRIPTION", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  D <- desc::desc()
  deps <- D$get_deps()

  expected_rextendr <- as.character(utils::packageVersion("rextendr"))
  expected_sysreq <- as.character(glue::glue(SYSREQ, msrv = MSRV))
  expected_r_version <- as.character(glue::glue(">= {R_MIN}"))

  # fields are added
  expect_all_true(D$has_fields(c(
    "Config/rextendr/version",
    "SystemRequirements"
  )))
  expect_true(D$has_dep("R", "Depends"))

  # fields have right values
  expect_identical(D$get_field("Config/rextendr/version"), expected_rextendr)
  expect_identical(D$get_field("SystemRequirements"), expected_sysreq)
  expect_identical(deps$version[deps$package == "R"], expected_r_version)
})

test_that("use_extendr() keeps existing DESCRIPTION fields when overwrite = FALSE", {
  local_package("testpkg")

  D <- desc::desc()
  D$set("Config/rextendr/version" = "0.0.0")
  D$set("SystemRequirements" = "testreq")
  D$set_dep("R", "Depends", ">= 4.0")

  use_extendr(overwrite = FALSE, quiet = TRUE)
  deps <- D$get_deps()

  expect_identical(D$get_field("Config/rextendr/version"), "0.0.0")
  expect_identical(D$get_field("SystemRequirements"), "testreq")
  expect_identical(deps$version[deps$package == "R"], ">= 4.0")
})

test_that("use_extendr() keeps existing files when overwrite = FALSE", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  files <- map_chr(SCAFFOLD, glue::glue, pkg_name = "testpkg")
  walk(files, function(path) brio::write_lines("modified", path))
  use_extendr(overwrite = FALSE, quiet = TRUE)

  is_modified <- map_lgl(files, function(path) {
    identical(brio::read_lines(path), "modified")
  })

  expect_all_true(is_modified)
})

test_that("use_extendr() is silent when quiet = TRUE", {
  local_package("testpkg")
  expect_no_message(use_extendr(quiet = TRUE))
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

test_that("use_extendr() creates R/ when it is missing", {
  path <- withr::local_tempdir(pattern = "testpkg")
  usethis::local_project(path, force = TRUE, quiet = TRUE)
  usethis::use_description(check_name = FALSE)

  use_extendr(quiet = TRUE)

  expect_true(file.exists(file.path("R", "extendr-wrappers.R")))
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

test_that("use_extendr() updates .Rbuildignore and .gitignore", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  build_ignore <- brio::read_lines(".Rbuildignore")
  git_ignore <- brio::read_lines(".gitignore")

  is_build_ignored <- stringi::stri_detect_regex(
    SCAFFOLD_BUILD_IGNORE,
    paste(build_ignore, collapse = "|")
  )

  expect_all_true(is_build_ignored)
  expect_all_true(SCAFFOLD_GIT_IGNORE %in% git_ignore)
})

test_that("use_extendr() does not allow invalid rust names", {
  local_package("testPackage")
  expect_error(
    use_extendr(crate_name = "22unsupported"),
    "`crate_name` must be a valid Rust name"
  )
  expect_error(
    use_extendr(lib_name = "@unsupported"),
    "`lib_name` must be a valid Rust name"
  )
})

test_that("use_extendr() writes to path, not the working directory", {
  # create pkg dir and move into it
  path <- local_package("testpkg")

  # create temp dir and move there
  withr::local_dir(withr::local_tempdir())

  # call use_extendr from temp dir to add scaffolding to pkg dir
  use_extendr(path = path, quiet = TRUE)

  # check for evidence that scaffolding arrived in pkg dir
  expect_true(file.exists(file.path(path, "src", "entrypoint.c")))
  expect_false(dir.exists("src"))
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

# use-rextendr-template --------------------------------------------------
test_that("use_rextendr_template() overwrites existing files when overwrite = TRUE", {
  local_package("testpkg")
  dir.create("src")
  save_as <- file.path("src", "Makevars.in")
  brio::write_lines("old", save_as)

  use_rextendr_template(
    "Makevars.in.template",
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
      "Makevars.in.template",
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
    "Makevars.in.template",
    save_as = save_as,
    data = list(lib_name = "new"),
    overwrite = NULL
  )

  expect_identical(brio::read_lines(save_as), "old")
})

# update-scaffold --------------------------------------------------------
test_that("update_scaffold() substitutes lib_name correctly", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)
  update_scaffold(lib_name = "new_lib", quiet = TRUE)

  # fmt: skip
  expected <- c(
    "src/Makevars.in"     = "libnew_lib.a",
    "src/Makevars.in"     = "-lnew_lib",
    "src/Makevars.win.in" = "libnew_lib.a",
    "src/Makevars.win.in" = "-lnew_lib"
  )
  observed <- map_chr(names(expected), brio::read_file)

  expect_all_true(stringi::stri_detect_fixed(observed, expected))
})

test_that("update_scaffold() overwrites modified scaffolding files", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  managed_templates <- setdiff(names(SCAFFOLD), SCAFFOLD_USER_OWNED)
  managed <- map_chr(SCAFFOLD[managed_templates], function(path) {
    glue::glue(path, pkg_name = "testpkg")
  })
  walk(managed, function(path) brio::write_lines("modified", path))
  update_scaffold(quiet = TRUE)

  is_modified <- map_lgl(managed, function(path) {
    identical(brio::read_lines(path), "modified")
  })

  expect_all_false(is_modified)
})

test_that("update_scaffold() leaves user-owned files untouched", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  user_owned <- SCAFFOLD[SCAFFOLD_USER_OWNED]
  walk(user_owned, function(path) brio::write_lines("modified", path))
  update_scaffold(quiet = TRUE)

  is_modified <- map_lgl(user_owned, function(path) {
    identical(brio::read_lines(path), "modified")
  })

  expect_all_true(is_modified)
})

test_that("update_scaffold() removes deprecated scaffolding files", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  deprecated <- file.path("src", "rust", c("document.c", "document.rs"))
  file.create(deprecated)
  update_scaffold(quiet = TRUE)

  expect_all_false(file.exists(deprecated))
})

test_that("update_scaffold() errors when DESCRIPTION is missing", {
  path <- withr::local_tempdir()
  file.create(file.path(path, ".here"))

  expect_error(update_scaffold(path, quiet = TRUE), "DESCRIPTION not found")
})

test_that("update_scaffold() does not allow invalid rust names", {
  local_package("testpkg")
  use_extendr(quiet = TRUE)

  expect_error(
    update_scaffold(lib_name = "@unsupported", quiet = TRUE),
    "`lib_name` must be a valid Rust name"
  )
})
