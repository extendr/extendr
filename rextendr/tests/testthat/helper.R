#' Does code throw an rextendr_error?
#'
#' `expect_rextendr_error()` expects an error of class `rextendr_error`, as
#' thrown by `ui_throw()`.
#'
#' @param ... arguments passed to [testthat::expect_error()]
expect_rextendr_error <- function(...) {
  testthat::expect_error(..., class = "rextendr_error")
}

# Create a local package in a temporary directory and set it as the working
# directory and active usethis project. Both are reverted and the package
# deleted when `envir` exits at the end of a `test_that()` call.
local_package <- function(name, envir = parent.frame()) {
  tmp_dir <- withr::local_tempdir(.local_envir = envir)
  path <- file.path(tmp_dir, name)
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  usethis::create_package(path, rstudio = FALSE, open = FALSE)
  usethis::local_project(path, quiet = TRUE, .local_envir = envir)
  invisible(path)
}

#' Helper function for skipping tests when cargo subcommand is unavailable
#' @param args Character vector, arguments to the `cargo` command. Pass to [processx::run()]'s args param.
skip_if_cargo_unavailable <- function(args = "--help") {
  tryCatch(
    {
      processx::run("cargo", args, error_on_status = TRUE)
    },
    error = function(e) {
      message <- paste0(
        "`cargo ",
        paste0(args, collapse = " "),
        "` is not available."
      )
      testthat::skip(message)
    }
  )
}

#' Helper function for skipping tests when the test possibly fails because of
#' the path length limit. This only happens on R (<= 4.2) on Windows.
skip_on_R42_win <- function() {
  if (.Platform$OS.type == "windows" && getRversion() < "4.3") {
    testthat::skip("Long path is not supported by this version of Rtools.")
  }
}

skip_if_opted_out_of_dev_tests <- function() {
  env_var <- Sys.getenv("REXTENDR_SKIP_DEV_TESTS") |>
    stringi::stri_trim_both() |>
    stringi::stri_trans_tolower()

  if (env_var == "true" || env_var == "1") {
    testthat::skip("Dev extendr tests disabled")
  }
}
