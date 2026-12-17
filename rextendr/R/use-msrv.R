#' Set the minimum supported rust version (MSRV)
#'
#' `use_msrv()` sets the minimum supported rust version for your R package.
#'
#' @param version character scalar, the minimum supported Rust version.
#' @param path character scalar, path to folder containing DESCRIPTION file.
#' @param overwrite default `FALSE`. Overwrites the `SystemRequirements` field if already set when `TRUE`.
#' @param quiet Logical indicating whether any progress messages should be
#'   generated or not.
#'
#' @details
#'
#' The minimum supported rust version (MSRV) is determined by the
#' `SystemRequirements` field in a package's `DESCRIPTION` file. For example, to
#' set the MSRV to `1.67.0`, the `SystemRequirements` must have
#' `rustc >= 1.67.0`.
#'
#' By default, there is no MSRV set. However, some crates have features that
#' depend on a minimum version of Rust. As of this writing the version of Rust
#' on CRAN's Fedora machine's is 1.69. If you require a version of Rust that is
#' greater than that, you must set it in your DESCRIPTION file.
#'
#' It is also important to note that if CRAN's machines do not meet the
#' specified MSRV, they will not be able to build a binary of your package. As a
#' consequence, if users try to install the package they will be required to
#' have Rust installed as well.
#'
#' To determine the MSRV of your R package, we recommend installing the
#' `cargo-msrv` cli. You can do so by running `cargo install cargo-msrv`. To
#' determine your MSRV, set your working directory to `src/rust` then run
#' `cargo msrv`. Note that this may take a while.
#'
#' For more details, please see
#' [cargo-msrv](https://github.com/foresterre/cargo-msrv).
#'
#' @return `version`
#' @export
#'
#' @examples
#' \dontrun{
#' use_msrv("1.67.1")
#' }
#'
use_msrv <- function(version, path = ".", overwrite = FALSE, quiet = FALSE) {
  check_string(version)
  check_string(path)
  check_bool(overwrite)
  check_bool(quiet)
  local_quiet_cli(quiet)

  version <- rlang::try_fetch(
    numeric_version(version),
    error = function(cnd) {
      cli::cli_abort("Invalid version provided")
    }
  )

  usethis::local_project(path, quiet = quiet)

  if (!file.exists("DESCRIPTION")) {
    cli::cli_abort("DESCRIPTION not found at {.path {path}}")
  }

  D <- desc::desc()

  old <- D$get_field("SystemRequirements", default = NA_character_)
  new <- glue::glue(SYSREQ, msrv = version)
  is_custom <- !is.na(old) && old != glue::glue(SYSREQ, msrv = MSRV)

  if (is_custom && !overwrite) {
    cli::cli_alert(
      "{.field SystemRequirements} already set in {.file DESCRIPTION}. Skip writing the field."
    )
  } else {
    cli::cli_alert_info(
      "In {.file DESCRIPTION}, setting {.field SystemRequirements}: {.str {new}}"
    )
    D$set("SystemRequirements" = new)
    D$write()
  }

  invisible(version)
}
