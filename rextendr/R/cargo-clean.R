#' Clean Rust binaries and package cache.
#'
#' Removes Rust binaries (such as `.dll`/`.so` libraries), C wrapper object files,
#' invokes `cargo clean` to reset cargo target directory
#' (found by default at `pkg_root/src/rust/target/`).
#' Useful when Rust code should be recompiled from scratch.
#'
#' @param path character scalar, path to R package root.
#' @param echo logical scalar, should cargo command and outputs be printed to
#' console (default is `TRUE`)
#'
#' @return character vector with names of all deleted files (invisibly).
#'
#' @export
#'
#' @examples
#' \dontrun{
#' clean()
#' }
clean <- function(path = ".", echo = TRUE) {
  check_string(path)
  check_bool(echo)

  rust_dir <- find_extendr_crate(path = path)

  # Note: This should be adjusted if `TARGET_DIR` changes in `Makevars`
  target_dir <- file.path(rust_dir, "target")
  if (!dir.exists(target_dir)) {
    cli::cli_abort(c(
      "Could not clean binaries.",
      "Target directory not found at {.path {target_dir}}."
    ))
  }

  cargo(
    c("clean", glue::glue("--target-dir={target_dir}")),
    wd = rust_dir,
    echo = echo
  )

  root <- rprojroot::find_package_root_file(path = path)
  pkgbuild::clean_dll(path = root)
}
