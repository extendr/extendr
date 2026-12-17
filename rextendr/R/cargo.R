#' Run Cargo subcommands
#'
#' Invoke `cargo` in R. This function delegates to `processx::run("cargo")`,
#' enabling calls such as `cargo("test")` or `cargo("check")`. This is mainly
#' useful for setting the working directory for `cargo` calls in an R package.
#'
#' @param args character vector, the Cargo subcommand and flags to be executed.
#' @param wd character scalar, working directory (default `<rpkg>/src/rust/`).
#' @param error_on_status logical scalar, whether to error on a non-zero exit
#'   status (default `TRUE`).
#' @param echo logical scalar, whether to print standard output and error to the
#'   console (default `TRUE`).
#' @param env character vector, environment variables of the child process.
#' @param parse_json logical scalar, whether to parse JSON-structured standard
#'   output into a list (default `FALSE`).
#' @param error_call the defused call with which the function running in the
#'   frame was invoked (default `rlang::caller_env()`).
#' @param ... additional arguments passed to [`processx::run()`].
#'
#' @returns
#' By default, a list with elements `status`, `stdout`, `stderr`, and `timeout`,
#' invisibly. See [`processx::run()`] for more details. If `parse_json = TRUE`,
#' result of parsing JSON-structured standard output.
#'
#' @details
#' When `env = NULL` (default), the Rtools linker is configured on Windows. On
#' other systems, `~/.cargo/bin` is appended as a fallback to `PATH`. Supplying
#' `env` replaces these defaults.
#'
#' `parse_json = TRUE` expects standard output to be a single JSON document, as
#' from `cargo metadata`. Line-delimited output, as from
#' `--message-format=json`, will fail to parse.
#'
#' @export
#' @examplesIf nzchar(Sys.which("cargo"))
#' cargo("version", wd = ".")
cargo <- function(
  args,
  parse_json = FALSE,
  echo = TRUE,
  wd = NULL,
  env = NULL,
  error_on_status = TRUE,
  error_call = rlang::caller_env(),
  ...
) {
  check_character(args, call = error_call)
  check_string(wd, allow_null = TRUE, call = error_call)
  check_bool(error_on_status, call = error_call)
  check_bool(echo, call = error_call)
  check_character(env, allow_null = TRUE, call = error_call)
  check_bool(parse_json, call = error_call)

  if (rlang::is_null(env)) {
    if (is_windows()) {
      # Link with Rtools' GCC.
      # rustc passes `-lgcc_eh`, which is unavailable to Rtools42+ (R >= 4.2),
      # so point the linker at an empty mock.
      libgcc_path <- file.path(tempdir(), "libgcc_mock")
      dir.create(libgcc_path, showWarnings = FALSE)
      file.create(file.path(libgcc_path, "libgcc_eh.a"))
      env <- c(
        "current",
        CARGO_TARGET_X86_64_PC_WINDOWS_GNU_LINKER = "x86_64-w64-mingw32.static.posix-gcc.exe",
        LIBRARY_PATH = paste0(libgcc_path, ";", Sys.getenv("LIBRARY_PATH"))
      )
    } else {
      # Set ~/.cargo/bin as a fallback to ensure it can be invoked.
      cargo_path <- paste(
        Sys.getenv("PATH"),
        path.expand("~/.cargo/bin"),
        sep = ":"
      )
      env <- c("current", PATH = cargo_path)
    }
  }

  if (rlang::is_null(wd)) {
    wd <- find_extendr_crate(getwd(), error_call = error_call)
  }

  if (rlang::is_true(cli::num_ansi_colors() > 1L)) {
    env <- c(env, CARGO_TERM_COLOR = "always")
  }

  out <- processx::run(
    command = "cargo",
    args = args,
    error_on_status = error_on_status,
    wd = wd,
    echo = echo,
    echo_cmd = echo,
    env = env,
    ...
  )

  stdout <- out[["stdout"]]

  if (!rlang::is_string(stdout)) {
    cli::cli_abort(
      "{.code cargo {paste(args, collapse = ' ')}} failed to return stdout.",
      call = error_call
    )
  }

  if (parse_json) {
    res <- rlang::try_fetch(
      jsonlite::parse_json(stdout, simplifyDataFrame = TRUE),
      error = function(cnd) {
        cli::cli_abort(
          c("Failed to parse {.code stdout} as json:", " " = "{stdout}"),
          call = error_call
        )
      }
    )
    return(res)
  }

  invisible(out)
}
