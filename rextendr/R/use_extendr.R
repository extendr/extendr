# Template files mapped to their destination paths in a generated package
.scaffold <- c(
  "entrypoint.c" = "src/entrypoint.c",
  "Makevars.in" = "src/Makevars.in",
  "Makevars.win.in" = "src/Makevars.win.in",
  "cleanup" = "cleanup",
  "cleanup.win" = "cleanup.win",
  "_gitignore" = "src/.gitignore",
  "Cargo.toml.template" = "src/rust/Cargo.toml",
  "lib.rs" = "src/rust/src/lib.rs",
  "win.def" = "src/{pkg_name}-win.def",
  "extendr-wrappers.R" = "R/extendr-wrappers.R",
  "document.R" = "tools/document.R",
  "msrv.R" = "tools/msrv.R",
  "config.R" = "tools/config.R",
  "configure" = "configure",
  "configure.win" = "configure.win"
)

# Templates that users may edit, skipped in update_scaffold()
.scaffold_user_owned <- c(
  "_gitignore",
  "Cargo.toml.template",
  "lib.rs",
  "extendr-wrappers.R"
)

# Generated paths excluded from the package build
.scaffold_build_ignore <- c(
  "src/.cargo",
  "src/rust/vendor",
  "src/rust/target",
  "src/Makevars",
  "src/Makevars.win"
)

# Generated paths excluded from git
.scaffold_git_ignore <- c(
  "src/rust/vendor",
  "src/Makevars",
  "src/Makevars.win"
)

#' Set up a package for use with Rust extendr code
#'
#' Create the scaffolding needed to add Rust extendr code to an R package.
#' `use_extendr()` adds a small Rust library with a single Rust function that
#' returns the string `"Hello {name}!"`. It also adds wrapper code so this Rust
#' function can be called from R with `hello(name = "world")`.
#'
#' @param path File path to the package for which to generate wrapper code.
#' @param crate_name String that is used as the name of the Rust crate,
#'   specifically `[package] name` in `Cargon.toml`. If `NULL` (default),
#'   sanitized R package name is used instead.
#' @param lib_name String that is used as the name of the Rust library,
#'   specifically `[lib] name` in `Cargo.toml`. If `NULL` (default), sanitized R
#'   package name is used instead.
#' @param quiet Logical indicating whether any progress messages should be
#'   generated or not.
#' @param overwrite Logical scalar or `NULL` indicating whether the files in the
#'   `path` should be overwritten. If `NULL` (default), the function will ask
#'   the user whether each file should be overwritten in an interactive session
#'   or do nothing in a non-interactive session. If `FALSE` and each file
#'   already exists, the function will do nothing. If `TRUE`, all files will be
#'   overwritten.
#' @param edition String indicating which Rust edition is used; Default `"2021"`.
#'
#' @return A logical value (invisible) indicating whether any package files were
#'   generated or not.
#'
#' @details
#' ## Generated files
#'
#' - `R/extendr-wrappers.R`: auto-generated R wrappers. Do not edit by hand.
#' - `src/entrypoint.c`: C entry point forwarding R's routine registration to
#'   the Rust library.
#' - `src/Makevars.in` / `src/Makevars.win.in`: Makefile templates compiled and
#'    employed at package build time.
#' - `src/<pkg>-win.def`: Windows DLL export definitions.
#' - `src/.gitignore`: Ignores compiled artifacts, Cargo directories, and
#'   generated `Makevars` files.
#' - `src/rust/Cargo.toml`: Rust package manifest with crate name, edition,
#'   `extendr-api` dependency, and release profile settings.
#' - `src/rust/src/lib.rs`: Main Rust library with an example `hello("world")`
#'   function and the `extendr_module!` macro.
#' - `tools/document.R`: an R script that writes `R/extendr-wrappers.R`
#'   by introspecting exported function metadata at build time.
#' - `tools/msrv.R`: Verifies the installed Rust toolchain meets the MSRV in
#'   `DESCRIPTION`.
#' - `tools/config.R`: Reads `tools/msrv.R`, checks `DEBUG`/`NOT_CRAN` env
#'   vars, and writes the final `Makevars` file from the `.in` template.
#' - `configure` / `configure.win`: Shell scripts run before compilation that
#'   invoke `tools/config.R` via `Rscript`.
#' - `cleanup` / `cleanup.win`: Shell scripts that remove `src/Makevars` on
#'   package uninstall.
#'
#' @export
use_extendr <- function(
  path = ".",
  crate_name = NULL,
  lib_name = NULL,
  quiet = FALSE,
  overwrite = NULL,
  edition = c("2021", "2018")
) {
  check_string(path, class = "rextendr_error")
  check_string(crate_name, allow_null = TRUE, class = "rextendr_error")
  check_string(lib_name, allow_null = TRUE, class = "rextendr_error")
  check_bool(quiet, class = "rextendr_error")
  check_bool(overwrite, allow_null = TRUE, class = "rextendr_error")
  local_quiet_cli(quiet)

  edition <- rlang::arg_match(edition, error_call = rlang::caller_call())

  if (!interactive()) {
    overwrite <- overwrite %||% FALSE
  }

  # Root path computed from user input
  root_path <- try_get_normalized_path(
    function() rprojroot::find_package_root_file(path = path)
  )
  # Root path computed from `{usethis}`
  usethis_proj_path <- try_get_proj_path()

  # If they do not match, something is off, try to set up temporary project
  if (!isTRUE(root_path == usethis_proj_path)) {
    usethis::local_project(path, quiet = quiet)
  }

  # Check project path once again
  usethis_proj_path <- try_get_proj_path()
  # Check what is current working directory
  curr_path <- try_get_normalized_path(getwd)

  # If they do not match, let's temporarily change working directory
  if (!isTRUE(curr_path == usethis_proj_path)) {
    withr::local_dir(usethis_proj_path)
  }

  # At this point, our working directory is at the project root and
  # we have an active `{usethis}` project

  rextendr_setup()

  pkg_name <- pkg_name()
  mod_name <- as_valid_rust_name(pkg_name)

  if (is.null(crate_name)) {
    crate_name <- mod_name
  } else {
    throw_if_invalid_rust_name(crate_name)
  }

  if (is.null(lib_name)) {
    lib_name <- mod_name
  } else {
    throw_if_invalid_rust_name(lib_name)
  }

  # fetch extendr-api version from options
  # this is defined in zzz.R
  # defaults to latest stable version or falls back to "*"
  extendr_api_version <- options("rextendr.extendr_deps")[[1]][["extendr-api"]]

  cargo_toml_content <- to_toml(
    package = list(
      name = crate_name,
      publish = FALSE,
      version = "0.1.0",
      edition = edition,
      `rust-version` = "1.65"
    ),
    lib = list(
      `crate-type` = array("staticlib", 1),
      name = lib_name
    ),
    dependencies = list(
      `extendr-api` = extendr_api_version
    ),
    `profile.release` = list(
      lto = TRUE,
      `codegen-units` = 1
    )
  )

  scaffold_data <- list(
    cargo_toml_content = cargo_toml_content,
    lib_name = lib_name,
    mod_name = mod_name,
    pkg_name = pkg_name
  )

  # create scaffold directories
  walk(
    unique(dirname(.scaffold)),
    dir.create,
    recursive = TRUE,
    showWarnings = FALSE
  )

  for (template in names(.scaffold)) {
    is_wrapper <- template == "extendr-wrappers.R"
    use_rextendr_template(
      template,
      save_as = glue::glue(.scaffold[[template]]),
      overwrite = if (is_wrapper) FALSE else overwrite,
      data = scaffold_data
    )
  }

  # create settings.json file when running in VS Code or Positron
  ide_envvars <- Sys.getenv(c(
    "VSCODE_PID",
    "VSCODE_CWD",
    "VSCODE_IPC_HOOK_CLI",
    "POSITRON",
    "POSITRON_LONG_VERSION",
    "POSITRON_MODE",
    "POSITRON_VERSION"
  ))
  if (
    any(nzchar(ide_envvars)) || tolower(Sys.getenv("TERM_PROGRAM")) == "vscode"
  ) {
    use_vscode()
  }

  # configure needs to be made executable
  # ignore for Windows
  if (.Platform[["OS.type"]] == "unix") {
    Sys.chmod("configure", "0755")
  }

  # Set the minimum version of R to 4.2 which is 64 bit
  usethis::use_package("R", "Depends", "4.2")

  usethis::use_build_ignore(.scaffold_build_ignore)
  usethis::use_git_ignore(.scaffold_git_ignore)

  cli::cli_alert_success(
    "Finished configuring {.pkg extendr} for package {.pkg {pkg_name}}."
  )
  cli::cli_ul(
    c(
      "Please run {.fun devtools::document} for changes to take effect."
    )
  )
  # encourage use of use_extendr__badge
  cli::cli_alert_info(
    "Call {.fn use_extendr_badge} to add an extendr badge to your {.file README}"
  )

  invisible(TRUE)
}

try_get_normalized_path <- function(path_fn) {
  tryCatch(
    normalizePath(path_fn(), winslash = "/", mustWork = FALSE),
    error = function(e) NA
  )
}

try_get_proj_path <- function() {
  try_get_normalized_path(usethis::proj_get)
}

#' Convert R package name into equivalent valid Rust name.
#'
#' @param name \[ character(n) \] R names to convert.
#' @return \[ character(n) \] Equivalent Rust name (if exists), otherwise `NA`.
#' @noRd
as_valid_rust_name <- function(name) {
  rust_name <- stringi::stri_replace_all_regex(name, "[^\\w-]", "_")
  if (stringi::stri_detect_regex(rust_name, "^\\d")) {
    rust_name <- paste0("_", rust_name)
  }
  throw_if_invalid_rust_name(rust_name)
  rust_name
}

#' Verifies if a function argument is a valid Rust name.
#'
#' @param name \[ string \] Tested caller function argument.
#' @param call \[ env \] Environment of the caller, passed to `cli::cli_abort()`.
#' @noRd
throw_if_invalid_rust_name <- function(name, call = caller_env()) {
  quo <- rlang::enquo(name) # nolint: object_usage_linter
  # We require the name starts with a letter,
  # ends with a letter or digit,
  # and contains only alphanumeric ASCII chars, `-` or `_`.
  if (
    !rlang::is_scalar_character(name) ||
      !stringi::stri_detect_regex(name, "^[A-z][\\A-z0-9_-]*[A-z0-9]$")
  ) {
    cli::cli_abort(
      c(
        "Argument {.arg {as_name(quo)}} is invalid.",
        "!" = "{.code {as_label(name)}} cannot be used as Rust package or library name."
      ),
      call = call,
      class = "rextendr_error"
    )
  }
}

#' Write templates from `inst/templates`
#'
#' `use_rextendr_template()` is a wrapper around `usethis::use_template()` when
#' `overwrite` is `NULL` and otherwise implements a simple version of `use_template()`.
#'
#' @inheritParams usethis::use_template
#' @inheritParams use_extendr
#' @param overwrite Logical scalar or `NULL` indicating whether the file in the `path` should be overwritten.
#' If `FALSE` and the file already exists, the function will do nothing.
#' If `NULL`, the function will ask the user whether the file should
#' be overwritten in an interactive session or do nothing in a non-interactive session.
#' Otherwise, the file will be overwritten.
#' @noRd
use_rextendr_template <- function(
  template,
  save_as = template,
  data = list(),
  overwrite = NULL
) {
  if (isFALSE(overwrite) && file.exists(save_as)) {
    cli::cli_alert(
      "File {.path {save_as}} already exists. Skip writing the file."
    )
    return(invisible(NULL))
  }

  if (isTRUE(overwrite)) {
    unlink(save_as)
  }

  usethis::use_template(
    template,
    save_as = save_as,
    data = data,
    open = FALSE,
    package = "rextendr"
  )
}


pkg_name <- function(path = ".") {
  x <- desc::desc(rprojroot::find_package_root_file("DESCRIPTION", path = path))
  x$get("Package")
}
