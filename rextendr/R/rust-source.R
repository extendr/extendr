the <- rlang::new_environment()
the$build_dir <- NULL
the$count <- 1L

#' Compile Rust code and call from R
#'
#' Compiles and loads Rust code, supplied either as a file or a string, for use
#' in R.
#'
#' @param file character scalar, input rust file to source. The file must
#'   contain its own `use extendr_api::prelude::*;` and `extendr_module!` call,
#'   as these are not generated like they are for `code`. See Details for more
#'   information.
#' @param code character scalar, input rust code to be used instead of `file`.
#' @param env environment, the R environment in which the wrapping functions
#'   will be defined. Default is `parent.frame()`.
#' @param echo logical scalar, whether to print standard output and errors of
#'   `cargo` commands to the console. Default is `FALSE`.
#' @param quiet logical scalar, whether to print `cli` errors and warnings.
#'   Default is `FALSE`.
#' @param opts `extendr_opts` list, set using [extendr_options()]. Default is
#'   `NULL`.
#' @param ... user supplied extendr options to be injected into the
#'   `extendr_opts` list (for backwards compatibility).
#'
#' @return The result from [dyn.load()], which is an object of class
#'   `DLLInfo`. See [getLoadedDLLs()] for more details.
#'
#' @details
#' The extendr crate requires that all functions be registered with
#' `extendr_module!` so that R `.Call()` wrappers can be generated and the Rust
#' code can be called in R. When you pass a string of Rust code to `code`,
#' rextendr will scan your code for the `#[extendr]` macro, collect functions
#' and impls, and generate the `extendr_module!` for you. When you pass a path
#' to `file`, you must manually insert `extendr_module!` in `file` yourself,
#' just as you would when developing an R package with Rust code. If you pass a
#' string to `code` and set `generate_module_macro = FALSE`, that is basically
#' equivalent to using `file`, but with a string, meaning you will have to
#' insert the module yourself in that case, too.
#'
#' @seealso [rust_function()] for compiling a single function and
#'   [extendr_options()] for build options.
#' @export
#'
#' @examples
#' \dontrun{
#' # creating multiple rust functions at once
#' code <- r"(
#' #[extendr]
#' fn hello() -> &'static str {
#'     "Hello, world!"
#' }
#'
#' #[extendr]
#' fn test(a: &str, b: i64) {
#'     rprintln!("Data sent to Rust: {}, {}", a, b);
#' }
#' )"
#'
#' rust_source(code = code)
#' hello()
#' test("a string", 42)
#'
#' # use case with an external dependency: a function that converts
#' # markdown text to html, using the `pulldown_cmark` crate.
#' code <- r"(
#'   use pulldown_cmark::{Parser, Options, html};
#'
#'   #[extendr]
#'   fn md_to_html(input: &str) -> String {
#'     let mut options = Options::empty();
#'     options.insert(Options::ENABLE_TABLES);
#'     let parser = Parser::new_ext(input, options);
#'     let mut output = String::new();
#'     html::push_html(&mut output, parser);
#'     output
#'   }
#' )"
#'
#' rust_source(
#'   code = code,
#'   opts = extendr_options(
#'     dependencies = list(`pulldown-cmark` = "0.8")
#'   )
#' )
#'
#' md_text <- "# The story of the fox
#' The quick brown fox **jumps over** the lazy dog.
#' The quick *brown fox* jumps over the lazy dog."
#'
#' md_to_html(md_text)
#' }
rust_source <- function(
  file = NULL,
  code = NULL,
  env = parent.frame(),
  echo = FALSE,
  quiet = FALSE,
  opts = NULL,
  ...
) {
  check_bool(quiet)
  check_string(file, allow_null = TRUE)
  check_string(code, allow_null = TRUE)
  check_environment(env)
  check_bool(echo)
  local_quiet_cli(quiet)

  if (rlang::is_null(file) && rlang::is_null(code)) {
    cli::cli_abort("One of {.var file} or {.var code} must be non-null.")
  }

  if (!rlang::is_null(file) && !rlang::is_null(code)) {
    cli::cli_abort(c(
      "User supplied {.var file} and {.var code}.",
      "i" = "Please specify only one or the other, not both."
    ))
  }

  # replace any extendr_opts defaults with user-supplied values
  user_opts <- rlang::list2(...)

  if (rlang::is_null(opts)) {
    opts <- rlang::inject(extendr_options(!!!user_opts))
  } else if (!rlang::is_empty(user_opts)) {
    cli::cli_abort(c(
      "Options may be passed through `...` or `opts = extendr_options()`, not both!",
      "i" = "User is encouraged to use `extendr_options()`."
    ))
  }

  check_extendr_opts(opts)

  if (!opts[["cache_build"]] && !rlang::is_null(the$build_dir)) {
    cli::cli_alert_info("Removing build directory {.path {the$build_dir}}")
    unlink(the$build_dir, recursive = TRUE)
    the$build_dir <- NULL
  }

  if (rlang::is_null(the$build_dir)) {
    dir <- tempfile()
    dir.create(dir)
    dir.create(file.path(dir, "src"))
    dir.create(file.path(dir, ".cargo"))
    the$build_dir <- normalizePath(dir, winslash = "/")
  }

  cli::cli_alert_info("build directory: {.file {the$build_dir}}")

  # copy rust code into src/lib.rs and determine library name
  rust_file <- file.path(the$build_dir, "src", "lib.rs")

  if (rlang::is_null(code)) {
    file <- normalizePath(file, winslash = "/")
    file.copy(file, rust_file, overwrite = TRUE)
  } else {
    if (opts[["generate_module_macro"]]) {
      # Simple regular expressions are used to find functions or
      # implementations with the `#[extendr]` attribute, which can get confused
      # by valid Rust code, e.g. implementations for generics.
      # Comments are emptied but their lines kept, so line numbers match `code`.
      txt <- code

      # One pass finds both delimiters without overlaps: in `/*/**/*/`,
      # matching is left-to-right, so `/*/` can't yield both `/*` and `*/`.
      pos <- stringi::stri_locate_all_regex(txt, "/\\*|\\*/")[[1]]

      if (!is.na(pos[1, "start"])) {
        delims <- stringi::stri_sub(txt, pos[, "start"], pos[, "end"])
        depth <- cumsum(ifelse(delims == "/*", 1L, -1L))

        if (depth[length(depth)] != 0L) {
          n_open <- sum(delims == "/*") # nolint
          n_close <- sum(delims == "*/") # nolint
          cli::cli_abort(c(
            "Malformed comments.",
            "x" = "Number of start {.code /*} and end {.code */} \\
                  delimiters are not equal.",
            "i" = "Found {n_open} occurrence{?s} of {.code /*}.",
            "i" = "Found {n_close} occurrence{?s} of {.code */}."
          ))
        }

        if (any(depth < 0L)) {
          cli::cli_abort(c(
            "Malformed comments.",
            "x" = "{.code /*} and {.code */} are not paired correctly.",
            "i" = "This error may be caused by a code fragment like \\
                  {.code */ ... /*}."
          ))
        }

        # A top-level block spans from a delimiter entered at depth 0 to the
        # delimiter that returns to depth 0.
        prev_depth <- c(0L, depth[-length(depth)])
        comment_starts <- pos[prev_depth == 0L, "start"]
        comment_ends <- pos[depth == 0L, "end"]
        n_breaks <- stringi::stri_count_fixed(
          stringi::stri_sub(txt, comment_starts, comment_ends),
          "\n"
        )
        txt <- stringi::stri_sub_replace_all(
          txt,
          comment_starts,
          comment_ends,
          replacement = paste0(" ", strrep("\n", n_breaks))
        )
      }

      lns <- stringi::stri_split_lines1(txt)
      lns <- stringi::stri_replace_first_regex(lns, "//.*$", "")

      # Find lines which contain #[extendr] (allowing additional spaces)
      # Excludes #[extendr(default=...)] which is used for function arguments
      ids <- which(stringi::stri_detect_regex(
        lns,
        r"{#\s*\[\s*extendr(\s*\((?!.*default\s*=).*\))?\s*\]}"
      ))
      ends <- c(ids[-1], length(lns) + 1L) - 1L
      exports <- character(0)

      for (i in seq_along(ids)) {
        item <- lns[ids[i]:ends[i]]

        # Matches first occurrence of struct|enum|fn|impl<'a> item_name.
        meta <- stringi::stri_match_first_regex(
          glue::glue_collapse(item, sep = "\n"),
          "(?:(?<struct>struct)|(?<enum>enum)|(?<fn>fn)|(?<impl>impl)(?:\\s*<(?<lifetime>.+?)>)?)\\s+(?<name>(?:r#)?(?:_\\w+|[A-z]\\w*))" # nolint: line_length_linter
        )[1, ]

        # If no matches have been found, then the attribute is misplaced
        if (is.na(meta[1])) {
          # Double braces so cli prints the Rust code literally.
          shown <- intersect(ids[i] + 0:1, seq_along(lns))
          code_lines <- stringi::stri_replace_all_regex(
            stringi::stri_split_lines1(code)[shown],
            "([{}])",
            "$1$1"
          )

          # Figure spaces (digit width), since cli collapses regular ones.
          line_nums <- stringi::stri_pad_left(
            shown,
            max(nchar(shown)),
            pad = "\u2007"
          )

          cli::cli_abort(c(
            "Rust code contains invalid attribute macros.",
            "x" = "No valid {.code fn} or {.code impl} block follows \\
                  {.code #[extendr]}:",
            rlang::set_names(glue::glue("ln {line_nums} | {code_lines}"), " "),
            "i" = "If {.code #[extendr]} is used inside {.code macro_rules!}, set \\
                  {.arg generate_module_macro = FALSE} and write the \\
                  {.code extendr_module!} block by hand."
          ))
        }

        # structs and enums are not registered in the module
        item_type <- meta["impl"] %|% meta["fn"]
        if (!is.na(item_type)) {
          exports <- c(exports, glue::glue("{item_type} {meta['name']};"))
        }
      }

      code <- c(
        code,
        "extendr_module! {",
        glue::glue("mod {opts[['module_name']]};"),
        exports,
        "}"
      )
    }

    if (opts[["use_extendr_api"]]) {
      code <- c("use extendr_api::prelude::*;", code)
    }

    brio::write_lines(code, rust_file)
  }

  # generate lib name
  libname <- paste0("rextendr", the$count)

  # increment the count to avoid lib name collisions
  the$count <- the$count + 1L

  if (!opts[["cache_build"]]) {
    withr::defer({
      unlink(the$build_dir, recursive = TRUE)
      the$build_dir <- NULL
    })
  }

  # generate Cargo.toml file and compile shared library
  # create an empty list if no dependencies are provided
  dependencies <- opts[["dependencies"]] %||% list()
  extendr_deps <- opts[["extendr_deps"]]

  # enabled extendr features that we need to impute into all of the dependencies
  features <- opts[["features"]]

  if (!rlang::is_empty(features)) {
    extendr_api <- extendr_deps[["extendr-api"]]

    if (rlang::is_character(extendr_api)) {
      extendr_api <- list(version = extendr_api, features = array(features))
    } else if (rlang::is_list(extendr_api)) {
      existing_features <- extendr_api[["features"]] %||% character(0)
      extendr_api[["features"]] <- array(unique(c(existing_features, features)))
    } else {
      cli::cli_abort(
        "{.arg extendr_deps} contains an invalid reference to {.code extendr-api} crate."
      )
    }

    extendr_deps[["extendr-api"]] <- extendr_api
  }

  for (.name in names(extendr_deps)) {
    dependencies[[.name]] <- extendr_deps[[.name]]
  }

  cargo.toml_content <- to_toml(
    package = list(
      name = libname,
      version = "0.0.1",
      edition = RUST_EDITION,
      resolver = "2"
    ),
    lib = list(
      `crate-type` = array("cdylib", 1)
    ),
    dependencies = dependencies,
    `patch.crates-io` = opts[["patch.crates_io"]],
    `profile.perf` = list(
      inherits = "release",
      lto = "thin",
      `opt-level` = 3,
      panic = "abort",
      `codegen-units` = 1
    )
  )

  brio::write_lines(
    cargo.toml_content,
    file.path(the$build_dir, "Cargo.toml")
  )

  # add cargo configuration file to the package
  cargo_config.toml_content <- to_toml(
    build = list(
      rustflags = c("-C", "target-cpu=native"),
      `target-dir` = "target"
    )
  )

  brio::write_lines(
    cargo_config.toml_content,
    file.path(the$build_dir, ".cargo", "config.toml")
  )

  # append rtools path to the end of PATH on Windows
  if (opts[["use_rtools"]] && is_windows()) {
    if (!suppressMessages(pkgbuild::has_rtools())) {
      cli::cli_abort(c(
        "Unable to find Rtools that are needed for compilation.",
        "i" = "Required version is {.emph {pkgbuild::rtools_needed()}}."
      ))
    }

    # TODO: update this when R 5.0 is released.
    if (!identical(R.version$major, "4")) {
      cli::cli_abort("rextendr currently supports R 4.x on Windows.")
    }

    v <- getRversion()
    rtools_version <- max(10L * v$major + v$minor, 42L)
    rtools_home <- normalizePath(
      Sys.getenv(
        glue::glue("RTOOLS{rtools_version}_HOME"),
        glue::glue("C:\\rtools{rtools_version}")
      ),
      mustWork = TRUE
    )

    # c.f. https://github.com/wch/r-source/blob/f09d3d7fa4af446ad59a375d914a0daf3ffc4372/src/library/profile/Rprofile.windows#L70-L71 # nolint: line_length_linter
    subdir <- c("x86_64-w64-mingw32.static.posix", "usr")

    rtools_bin_path <- normalizePath(file.path(rtools_home, subdir, "bin"))
    withr::local_path(rtools_bin_path, action = "suffix")
  }

  # get target name, not null for Windows
  specific_target <- NULL

  if (is_windows()) {
    specific_target <- switch(
      R.version$arch,
      aarch64 = "aarch64-pc-windows-gnullvm",
      x86_64 = "x86_64-pc-windows-gnu",
      cli::cli_abort("Unknown Windows architecture")
    )
  }

  # get args for cargo build command
  args <- c(
    glue::glue("+{opts[['toolchain']]}"),
    "build",
    "--lib",
    glue::glue("--target={specific_target}"),
    glue::glue("--manifest-path={the$build_dir}/Cargo.toml"),
    glue::glue("--target-dir={the$build_dir}/target"),
    glue::glue("--profile={opts[['profile']]}"),
    if (!echo) "--quiet"
  )

  # try running cargo command
  out <- cargo(args, echo = echo, wd = getwd())

  # check for warnings
  if (!echo && nzchar(out[["stderr"]])) {
    cli::cli_verbatim(out[["stderr"]])
  }

  # load shared library, replacing `-` with `_` in its name, as Rust does
  # .Platform$dynlib.ext is not reliable on OS X, so need to work around it
  libfilename <- paste0(
    if (is_windows()) "" else "lib",
    stringi::stri_replace_all_fixed(libname, "-", "_"),
    if (is_macos()) {
      ".dylib"
    } else {
      .Platform$dynlib.ext
    }
  )

  target_folder <- if (rlang::is_null(specific_target)) {
    "target"
  } else {
    file.path("target", specific_target)
  }

  shared_lib <- file.path(
    the$build_dir,
    target_folder,
    if (opts[["profile"]] == "dev") "debug" else opts[["profile"]],
    libfilename
  )

  # Capture loaded dll
  dll_info <- dyn.load(shared_lib, local = TRUE, now = TRUE)

  # call `wrap__make_{module_name}_wrappers` to get the R wrappers as text
  wrappers <- rlang::try_fetch(
    {
      wrapper_function <- glue::glue(
        "wrap__make_{module_name}_wrappers",
        module_name = opts[["module_name"]]
      )
      .Call(
        wrapper_function,
        use_symbols = FALSE,
        package_name = dll_info[["name"]],
        PACKAGE = dll_info[["name"]]
      )
    },
    error = function(cnd) {
      cli::cli_abort("Failed to generate wrapper functions.", parent = cnd)
    }
  )

  eval(parse(text = wrappers), envir = env)

  # Invisibly returns to fulfill contract
  invisible(dll_info)
}
