# Get path to Rust crate in R package directory
find_extendr_crate <- function(
  path = ".",
  error_call = rlang::caller_env()
) {
  check_string(path, call = error_call)

  rust_folder <- rprojroot::find_package_root_file(
    "src",
    "rust",
    path = path
  )

  if (!dir.exists(rust_folder)) {
    cli::cli_abort(
      "Could not find Rust crate at {.path {rust_folder}}.",
      call = error_call
    )
  }

  rust_folder
}

# Silence `{cli}` output
# Use for functions that use cli output that should optionally be suppressed
local_quiet_cli <- function(quiet, env = rlang::caller_env()) {
  if (quiet) {
    withr::local_options(
      list("cli.default_handler" = function(...) {}),
      .local_envir = env
    )
  }
}

# Operating system checks
is_windows <- function() {
  identical(Sys.info()[["sysname"]], "Windows")
}

#' Inform the user that a development version of `extendr` is being used.
#'
#' This function returns a string that should be used inside of a `cli` function.
#' See `extendr_options()` for an example.
#'
#' @noRd
inf_dev_extendr_used <- function() {
  "Are you using a development version of {.code extendr}?"
}

#' Helper function for executing commands.
#'
#' @param cmd Character scalar, command to execute.
#' @param args Character vector, arguments passed to the command.
#' @return Character vector containing the stdout of the command or `NA_character_` if the command failed.
#'
#' @noRd
try_exec_cmd <- function(cmd, args = character()) {
  result <- tryCatch(
    processx::run(cmd, args, error_on_status = FALSE),
    error = function(...) list(status = -1)
  )
  if (result[["status"]] != 0) {
    NA_character_
  } else {
    stringi::stri_split_lines1(result$stdout)
  }
}

#' Replace missing values in vector
#'
#' @param data vector, data with missing values to replace
#' @param replace scalar, value to substitute for missing values in data
#' @param ... currently ignored
#'
#' @noRd
replace_na <- function(data, replace = NA, ...) {
  if (vctrs::vec_any_missing(data)) {
    missing <- vctrs::vec_detect_missing(data)
    data <- vctrs::vec_assign(
      data,
      missing,
      replace,
      x_arg = "data",
      value_arg = "replace"
    )
  }
  data
}

# Write named lists as TOML tables
#
# Each argument becomes a `[name]` table whose elements are key-value pairs.
# Values may be strings, numbers, logicals, vectors, or named lists (written as
# inline tables). Use `array()` to write a length-one vector as an array.
to_toml <- function(...) {
  tables <- list(...)
  if (!rlang::is_named2(tables)) {
    cli::cli_abort("Every TOML table must be named.")
  }

  sections <- character()
  for (name in names(tables)) {
    tbl <- glue::glue("[{name}]")
    pairs <- toml_pairs(tables[[name]])
    sections[[name]] <- paste(c(tbl, pairs), collapse = "\n")
  }
  paste(sections, collapse = "\n\n")
}

toml_pairs <- function(x) {
  if (!rlang::is_named2(x)) {
    cli::cli_abort("Every value in a TOML table must be named.")
  }
  values <- map_chr(x, toml_value)
  glue::glue("{names(x)} = {values}")
}

toml_value <- function(x) {
  if (is.list(x)) {
    return(paste0("{ ", paste(toml_pairs(x), collapse = ", "), " }"))
  }

  if (rlang::is_null(x) || anyNA(x)) {
    cli::cli_abort("TOML values cannot be {.code NULL} or {.code NA}.")
  }

  if (is.character(x) && any(grepl("['\n]", x))) {
    cli::cli_abort("TOML strings cannot contain {.code '} or line breaks.")
  }

  values <- if (is.character(x)) {
    paste0("'", x, "'")
  } else if (is.logical(x)) {
    tolower(as.character(x))
  } else {
    format(x, scientific = FALSE, trim = TRUE)
  }

  if (length(x) == 1L && !is.array(x)) {
    values
  } else {
    paste0("[ ", paste(values, collapse = ", "), " ]")
  }
}
