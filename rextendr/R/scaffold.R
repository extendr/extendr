# Template files mapped to their destination paths in a generated package
# fmt: skip
SCAFFOLD <- c(
  "entrypoint.c.template"       = "src/entrypoint.c",
  "Makevars.in.template"        = "src/Makevars.in",
  "Makevars.win.in.template"    = "src/Makevars.win.in",
  "cleanup.template"            = "cleanup",
  "cleanup.win.template"        = "cleanup.win",
  "_gitignore.template"         = "src/.gitignore",
  "Cargo.toml.template"         = "src/rust/Cargo.toml",
  "lib.rs.template"             = "src/rust/src/lib.rs",
  "win.def.template"            = "src/{pkg_name}-win.def",
  "extendr-wrappers.R.template" = "R/extendr-wrappers.R",
  "document.R.template"         = "tools/document.R",
  "msrv.R.template"             = "tools/msrv.R",
  "config.R.template"           = "tools/config.R",
  "configure.template"          = "configure",
  "configure.win.template"      = "configure.win"
)

# Templates that users may edit, skipped in update_scaffold()
SCAFFOLD_USER_OWNED <- c(
  "_gitignore.template",
  "Cargo.toml.template",
  "lib.rs.template",
  "extendr-wrappers.R.template"
)

# Generated paths excluded from the package build
SCAFFOLD_BUILD_IGNORE <- c(
  "src/.cargo",
  "src/rust/vendor",
  "src/rust/target",
  "src/Makevars",
  "src/Makevars.win"
)

# Generated paths excluded from git
SCAFFOLD_GIT_IGNORE <- c(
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
#'   overwritten. Existing `DESCRIPTION` fields are overwritten only if `TRUE`.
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
  check_string(path)
  check_string(crate_name, allow_null = TRUE)
  check_string(lib_name, allow_null = TRUE)
  check_bool(quiet)
  check_bool(overwrite, allow_null = TRUE)
  local_quiet_cli(quiet)

  edition <- rlang::arg_match(edition)

  if (!interactive()) {
    overwrite <- overwrite %||% FALSE
  }

  # move to project root
  usethis::local_project(path, quiet = quiet)

  # update description
  if (!file.exists("DESCRIPTION")) {
    cli::cli_abort("DESCRIPTION not found at {.path {path}}")
  }

  D <- desc::desc()
  cannot_overwrite <- !rlang::is_true(overwrite)

  if (D$has_fields("Config/rextendr/version") && cannot_overwrite) {
    cli::cli_alert("{.field Config/rextendr/version} already set. Skipping.")
  } else {
    pkg_ver <- as.character(utils::packageVersion("rextendr"))
    D$set("Config/rextendr/version" = pkg_ver)
    cli::cli_alert_success(
      "Setting {.field Config/rextendr/version} to {.str {pkg_ver}}."
    )
  }

  if (D$has_fields("SystemRequirements") && cannot_overwrite) {
    cli::cli_alert("{.field SystemRequirements} already set. Skipping.")
  } else {
    sys_req <- as.character(glue::glue(SYSREQ, msrv = MSRV))
    D$set("SystemRequirements" = sys_req)
    cli::cli_alert_success(
      "Setting {.field SystemRequirements} to {.str {sys_req}}."
    )
  }

  if (D$has_dep("R", "Depends") && cannot_overwrite) {
    cli::cli_alert("{.field Depends} on R already set. Skipping.")
  } else {
    r_dep <- as.character(glue::glue(">= {R_MIN}"))
    D$set_dep("R", "Depends", r_dep)
    cli::cli_alert_success("Setting {.field Depends} to {.str R ({r_dep})}.")
  }

  D$write()

  pkg_name <- D$get_field("Package")
  mod_name <- as_rust_name(pkg_name)
  crate_name <- crate_name %||% mod_name
  lib_name <- lib_name %||% mod_name
  check_rust_name(crate_name)
  check_rust_name(lib_name)

  extendr_api_version <- getOption("rextendr.extendr_deps")[["extendr-api"]]

  cargo_toml_content <- to_toml(
    package = list(
      name = crate_name,
      publish = FALSE,
      version = "0.1.0",
      edition = edition,
      `rust-version` = MSRV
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
    unique(dirname(SCAFFOLD)),
    dir.create,
    recursive = TRUE,
    showWarnings = FALSE
  )

  for (template in names(SCAFFOLD)) {
    is_wrapper <- template == "extendr-wrappers.R.template"
    use_rextendr_template(
      template,
      save_as = glue::glue(SCAFFOLD[[template]]),
      overwrite = if (is_wrapper) FALSE else overwrite,
      data = scaffold_data
    )
  }

  # create settings.json file when running in VS Code or Positron
  ide_envvars <- Sys.getenv(IDE_ENVVARS)
  term_program <- tolower(Sys.getenv("TERM_PROGRAM"))
  if (any(nzchar(ide_envvars)) || term_program == "vscode") {
    use_vscode()
  }

  # configure needs to be made executable (ignore for Windows)
  if (!is_windows()) {
    Sys.chmod("configure", "0755")
  }

  usethis::use_build_ignore(SCAFFOLD_BUILD_IGNORE)
  usethis::use_git_ignore(SCAFFOLD_GIT_IGNORE)

  cli::cli_bullets(c(
    "v" = "Finished configuring {.pkg extendr} for package {.pkg {pkg_name}}.",
    "*" = "Please run {.fun devtools::document} for changes to take effect.",
    "i" = "Call {.fn use_extendr_badge} to add an extendr badge to your {.file README}"
  ))

  invisible(TRUE)
}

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
#'   - `src/<pkg>-win.def`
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
  check_string(path)
  check_string(lib_name, allow_null = TRUE)
  check_bool(quiet)
  local_quiet_cli(quiet)

  usethis::local_project(path, quiet = quiet)

  if (!file.exists("DESCRIPTION")) {
    cli::cli_abort("DESCRIPTION not found at {.path {path}}")
  }

  D <- desc::desc()
  pkg_name <- D$get_field("Package")
  mod_name <- as_rust_name(pkg_name)
  lib_name <- lib_name %||% mod_name
  check_rust_name(lib_name)

  for (template in setdiff(names(SCAFFOLD), SCAFFOLD_USER_OWNED)) {
    use_rextendr_template(
      template,
      save_as = glue::glue(SCAFFOLD[[template]]),
      overwrite = TRUE,
      data = list(lib_name = lib_name, mod_name = mod_name)
    )
  }

  # remove deprecated scaffolding
  unlink(file.path("src", "rust", c("document.c", "document.rs")))

  extendr_version <- getOption("rextendr.extendr_deps")[["extendr-api"]]
  cli::cli_bullets(c(
    "v" = "Scaffolding updated.",
    "!" = "If your library name differs from the package name, re-run {.fn update_scaffold} with {.arg lib_name}.",
    "!" = "Check that {.file src/rust/Cargo.toml} sets {.code crate-type = [\"staticlib\"]}.",
    "i" = "Next, run in order:",
    " " = "{.code rextendr::use_crate(\"extendr-api\", version = \"{extendr_version}\")}",
    " " = "{.code rextendr::vendor_crates()}",
    " " = "{.code devtools::document()}"
  ))

  invisible(TRUE)
}

use_rextendr_template <- function(
  template,
  save_as = template,
  data = list(),
  overwrite = NULL
) {
  if (rlang::is_false(overwrite) && file.exists(save_as)) {
    cli::cli_alert(
      "File {.path {save_as}} already exists. Skip writing the file."
    )
    return(invisible(NULL))
  }

  if (rlang::is_true(overwrite)) {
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
