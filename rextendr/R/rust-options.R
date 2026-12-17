#' Options for compiling Rust code
#'
#' Builds the `extendr_opts` list passed to the `opts` argument of
#' [rust_source()] and [rust_function()]. It provides defaults for each option
#' and checks their types.
#'
#' @param cache_build logical scalar, whether builds should be cached between
#'   calls to [rust_source()].
#' @param dependencies character vector, dependencies to be added to `Cargo.toml`.
#' @param extendr_deps named list, versions of `extendr-*` crates. Defaults to
#'   `rextendr.extendr_deps` option (\code{list(`extendr-api` = "*")}) if
#'   `use_dev_extendr` is not `TRUE`, otherwise, uses
#'   `rextendr.extendr_dev_deps` option (\code{list(`extendr-api` = list(git =
#'   "https://github.com/extendr/extendr")}).
#' @param features character vector, `extendr-api` features that should be enabled.
#'  Supported values are `r toString(dQuote(EXTENDR_FEATURES, FALSE))`.
#'  Unknown features produce an error.
#' @param generate_module_macro logical scalar, whether the Rust module
#'   macro should be automatically generated from the code. Default is `TRUE`.
#'   Ignored for Rust source provided via `file`. Note that macro generation may
#'   fail in complex cases, for example, if `#[extendr]` is used inside
#'   `macro_rules!`. In that case, set `generate_module_macro = FALSE` and
#'   write the `extendr_module!` block by hand.
#' @param module_name character scalar, name of the module defined in the Rust source via
#'   `extendr_module!`. Default is `"rextendr"`. If `generate_module_macro` is `FALSE`
#'    or if `file` is specified, should *match exactly* the name of the module defined in the source.
#' @param patch.crates_io a named list where the name corresponds with the dependency to be patched and the values are a named list of dependency values—e.g. `git = "https://github.com/org/repo`.
#' @param profile character scalar, Rust profile. Can be either `"dev"`, `"release"` or `"perf"`.
#'  The default, `"dev"`, compiles faster but produces slower code.
#' @param toolchain character scalar, Rust toolchain. The default, `NULL`, compiles with the
#'  system default toolchain. Accepts valid Rust toolchain qualifiers,
#'  such as `"nightly"`, or (on Windows) `"stable-msvc"`.
#' @param use_dev_extendr logical scalar, whether to use development version of
#'   `extendr`. Has no effect if `extendr_deps` are set.
#' @param use_extendr_api logical scalar, whether `use extendr_api::prelude::*;`
#'   should be added at the top of the Rust source provided via `code`. Default
#'   is `TRUE`. Ignored for Rust source provided via `file`.
#' @param use_rtools logical scalar, whether to append the path to Rtools to the
#'   `PATH` variable on Windows using the `RTOOLS4X_HOME` environment variable
#'   (if it is set). The appended path depends on the process architecture. Does
#'   nothing on other platforms.
#' @param x an `extendr_opts` list.
#' @param ... unused.
#'
#' @return An `extendr_opts` list.
#' @seealso [rust_source()], [rust_function()]
#' @export
#'
#' @examples
#' # see default options
#' extendr_options()
#'
#' # compile with the release profile and extra dependencies
#' extendr_options(
#'   profile = "release",
#'   dependencies = list(`pulldown-cmark` = "0.8")
#' )
extendr_options <- function(
  cache_build = TRUE,
  dependencies = NULL,
  extendr_deps = NULL,
  features = character(0),
  generate_module_macro = TRUE,
  module_name = "rextendr",
  patch.crates_io = getOption("rextendr.patch.crates_io"),
  profile = c("dev", "release", "perf"),
  toolchain = getOption("rextendr.toolchain"),
  use_dev_extendr = FALSE,
  use_extendr_api = TRUE,
  use_rtools = TRUE
) {
  check_bool(cache_build)
  check_bool(generate_module_macro)
  check_string(module_name)
  check_rust_name(module_name)
  # check patch.crates_io list?
  profile <- rlang::arg_match(
    profile,
    values = c("dev", "release", "perf"),
    multiple = FALSE
  )
  check_string(toolchain, allow_null = TRUE)
  check_bool(use_dev_extendr)
  check_bool(use_extendr_api)
  check_bool(use_rtools)

  features <- unique(rlang::arg_match(
    features,
    EXTENDR_FEATURES,
    multiple = TRUE
  ))

  if (rlang::is_null(extendr_deps)) {
    if (use_dev_extendr) {
      extendr_deps <- getOption("rextendr.extendr_dev_deps")
    } else {
      extendr_deps <- getOption("rextendr.extendr_deps")
    }
  }

  if (
    !rlang::is_empty(features) && rlang::is_null(extendr_deps[["extendr-api"]])
  ) {
    cli::cli_abort(
      "{.arg extendr_deps} should contain a reference to {.code extendr-api} crate."
    )
  }

  structure(
    list(
      module_name = module_name,
      dependencies = dependencies,
      patch.crates_io = patch.crates_io,
      profile = profile,
      toolchain = toolchain,
      extendr_deps = extendr_deps,
      features = features,
      use_extendr_api = use_extendr_api,
      generate_module_macro = generate_module_macro,
      cache_build = cache_build,
      use_rtools = use_rtools,
      use_dev_extendr = use_dev_extendr
    ),
    class = c("extendr_opts", "list")
  )
}

#' @rdname extendr_options
#' @export
print.extendr_opts <- function(x, ...) {
  parameters <- names(x)
  values <- unlist(as.character(x), use.names = FALSE)

  df <- data.frame(VALUE = values)
  rownames(df) <- parameters

  cli::cli_text("extendr options")
  print(df, quote = FALSE)
}

# Check for `extendr_opts` list
check_extendr_opts <- function(opts, call = rlang::caller_env()) {
  if (!rlang::inherits_all(opts, c("extendr_opts", "list"))) {
    cli::cli_abort(
      c(
        "{.var opts} must be an {.cls extendr_opts} list.",
        "i" = "You can make sure it is by using `opts = extendr_options()`."
      ),
      call = call
    )
  }
}
