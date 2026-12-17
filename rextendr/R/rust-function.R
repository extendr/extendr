#' Compile a Rust function and call from R
#'
#' Compiles and loads a single Rust function for use in R. The `#[extendr]`
#' attribute is added to the function automatically, and the code is then
#' passed to [rust_source()].
#'
#' @inheritParams rust_source
#' @param code character scalar, the Rust function definition.
#' @param extendr_fn_options named list, extendr function options inserted
#'   into the `#[extendr(...)]` attribute. Supported options are
#'   `r toString(dQuote(EXTENDR_FN_OPTIONS, FALSE))`. Values must be character
#'   or logical scalars and cannot be `NULL`. Default is `NULL`.
#'
#' @inherit rust_source return
#' @seealso [rust_source()] for compiling multiple functions or a file and
#'   [extendr_options()] for build options.
#' @export
#'
#' @examples
#' \dontrun{
#' rust_function("fn add(a:f64, b:f64) -> f64 { a + b }")
#' add(2.5, 4.7)
#'
#' # pass options to the #[extendr] attribute
#' rust_function(
#'   "fn add_rng(a: f64, b: f64) -> f64 { a + b }",
#'   extendr_fn_options = list(use_rng = TRUE)
#' )
#'
#' # use the development version of `extendr-api` from GitHub
#' rust_function(
#'   "fn add(a: f64, b: f64) -> f64 { a + b }",
#'   opts = extendr_options(
#'     patch.crates_io = list(
#'       `extendr-api` = list(git = "https://github.com/extendr/extendr")
#'     )
#'   )
#' )
#' }
rust_function <- function(
  code,
  extendr_fn_options = NULL,
  env = parent.frame(),
  echo = FALSE,
  quiet = FALSE,
  opts = NULL,
  ...
) {
  check_bool(quiet)
  check_string(code)
  check_environment(env)
  check_bool(echo)
  local_quiet_cli(quiet)

  # if there are options passed to extendr macro, we need to insert them into
  # the macro call added before the function definition
  # note: only accepted values are logical and character
  if (!rlang::is_null(extendr_fn_options)) {
    # check names
    if (!rlang::is_named(extendr_fn_options)) {
      cli::cli_abort("{.var extendr_fn_options} must be a named list!")
    }

    # get names and values
    nms <- names(extendr_fn_options)

    unknown_names <- setdiff(nms, EXTENDR_FN_OPTIONS)
    if (!rlang::is_empty(unknown_names)) {
      cli::cli_abort(
        "Found unknown {.code extendr} function option{?s}: {.val {unknown_names}}."
      )
    }

    # check values
    if ("r_name" %in% nms) {
      check_string(extendr_fn_options[["r_name"]], allow_empty = FALSE)
    }
    if ("mod_name" %in% nms) {
      check_string(extendr_fn_options[["mod_name"]], allow_empty = FALSE)
    }
    if ("use_rng" %in% nms) {
      check_bool(extendr_fn_options[["use_rng"]])
    }
    if ("invisible" %in% nms) {
      check_bool(extendr_fn_options[["invisible"]])
    }

    vls <- map_chr(
      extendr_fn_options,
      function(.x) {
        if (rlang::is_character(.x)) {
          glue::glue('"{.x}"')
        } else if (rlang::is_logical(.x)) {
          tolower(as.character(.x))
        } else {
          as.character(.x)
        }
      }
    )

    # insert args into extendr macro
    extendr_args <- paste(nms, vls, sep = " = ", collapse = ", ")
    extendr_macro <- glue::glue("#[extendr({extendr_args})]")
  } else {
    extendr_macro <- "#[extendr]"
  }

  code <- paste(
    extendr_macro,
    stringi::stri_trim(code),
    sep = "\n"
  )

  rust_source(
    code = code,
    echo = echo,
    env = env,
    quiet = quiet,
    opts = opts,
    ...
  )
}
