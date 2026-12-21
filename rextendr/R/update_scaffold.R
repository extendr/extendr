#' Update extendr scaffolding
#'
#' When a new version of extendr or rextendr is released, this function updates
#' relevant scaffolding files to the new specification.
#'
#' @inheritParams use_extendr
#'
#' @return a logical scalar indicating whether scaffold updating was successful
#'
#' @details This function does not touch any build artifacts or files or folders
#'   generated when vendoring cargo. Cargo.lock and Cargo.toml are also left
#'   unchanged. Only the following files are re-written:
#'
#'   - `src/entrypoint.c`
#'   - `src/Makevars.in`
#'   - `src/Makevars.win.in`
#'   - `cleanup`
#'   - `cleanup.win`
#'   - `tools/document.R`
#'   - `tools/msrv.R`
#'   - `tools/config.R`
#'   - `configure`
#'   - `configure.win`
#'
#'   Note that deprecated scaffolding files are also deleted.
#'
#'   After updating these files, `update_scaffold()` will print a message that
#'   explains what to do next to get your package up-to-date with the latest
#'   versions of extendr and rextendr (provided `quiet = FALSE`, anyway). That
#'   will typically include handling dependency resolution, updating Cargo.toml
#'   and Cargo.lock, and vendoring crates for CRAN compliance. Usually, this
#'   will be accompanied by a more detailed blog post explaining the update
#'   process.
#'
#' @export
update_scaffold <- function(
  path = ".",
  lib_name = NULL,
  quiet = FALSE
) {
  check_string(path, class = "rextendr_error")

  check_string(lib_name, allow_null = TRUE, class = "rextendr_error")

  check_bool(quiet, class = "rextendr_error")

  local_quiet_cli(quiet)

  pkg_name <- pkg_name()
  mod_name <- as_valid_rust_name(pkg_name)

  if (rlang::is_null(lib_name)) {
    lib_name <- mod_name
  } else {
    throw_if_invalid_rust_name(lib_name)
  }

  for (template in setdiff(names(.scaffold), .scaffold_user_owned)) {
    use_rextendr_template(
      template,
      save_as = glue::glue(.scaffold[[template]]),
      overwrite = TRUE,
      data = list(lib_name = lib_name, mod_name = mod_name)
    )
  }

  # remove deprecated scaffolding
  unlink(file.path("src", "rust", c("document.c", "document.rs")))

  extendr_version <- getOption("rextendr.extendr_deps")[["extendr-api"]]
  toml_dependency <- sprintf('extendr-api = "%s"', extendr_version)
  use_crate_call <- sprintf(
    'rextendr::use_crate("extendr-api", version = "%s")',
    extendr_version
  )

  cli::cli_text()
  cli::cli_bullets(c(
    "v" = "Scaffolding updated successfully.",
    " " = "",
    "!" = "If your library name differs from the R package name, please",
    " " = "re-run {.fn update_scaffold} with an explicit {.arg lib_name}.",
    "!" = "Also make sure crate type is set to 'staticlib' in `Cargo.toml`, no 'rlib'.",
    " " = "It should look like this:"
  ))
  cli::cli_div(theme = list(".code" = list("margin-left" = 4)))
  cli::cli_code(c(
    " ",
    "[lib]",
    'crate-type = [ "staticlib" ]',
    " ",
    "[dependencies]",
    toml_dependency,
    " "
  ))
  cli::cli_end()
  cli::cli_alert_info("You should now call the following in order:")
  cli::cli_div(theme = list("ul" = list("margin-left" = 4)))
  cli::cli_ul(c(
    use_crate_call,
    "rextendr::vendor_crates()",
    "devtools::document()"
  ))
  cli::cli_end()
  cli::cli_text()

  invisible(TRUE)
}
