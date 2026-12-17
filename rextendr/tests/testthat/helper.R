#' Create a local package
#'
#' `local_package()` creates a package in a temporary directory and sets it as
#' the working directory and active usethis project. Both are reverted and the
#' package deleted when `envir` exits, usually at the end of a `test_that()`
#' call.
#'
#' @param name Name of the package, used as its directory name.
#' @param envir Environment whose exit triggers the clean-up.
#'
#' @return Path to the package root, invisibly.
#'
#' @noRd
local_package <- function(name, envir = parent.frame()) {
  tmp_dir <- withr::local_tempdir(.local_envir = envir)
  path <- file.path(tmp_dir, name)
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  usethis::create_package(path, rstudio = FALSE, open = FALSE)
  usethis::local_project(path, quiet = TRUE, .local_envir = envir)
  invisible(path)
}
