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

is_macos <- function() {
  identical(Sys.info()[["sysname"]], "Darwin")
}

# Convert R package name into equivalent valid Rust name
# Functionally, this amounts to replacing "." with "_", e.g. "my.pkg" becomes "my_pkg"
as_rust_name <- function(x) {
  rust_name <- stringi::stri_replace_all_regex(x, "[^\\w-]", "_")
  if (stringi::stri_detect_regex(rust_name, "^\\d")) {
    rust_name <- paste0("_", rust_name)
  }
  rust_name
}


# Verifies if a function argument is a valid Rust name
check_rust_name <- function(
  x,
  arg = rlang::caller_arg(x),
  call = rlang::caller_env()
) {
  if (!stringi::stri_detect_regex(x, "^[A-Za-z_][A-Za-z0-9_]*$")) {
    cli::cli_abort(
      "{.arg {arg}} must be a valid Rust name, not {.val {x}}.",
      call = call
    )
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
