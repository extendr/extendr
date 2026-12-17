# Create extendr package using Rstudio new project wizard
create_extendr_package <- function(path, ...) {
  check_string(path)

  # the RStudio wizard returns "" for blank text inputs
  args <- discard(rlang::list2(...), \(x) rlang::is_string(x, ""))

  # build package directory, but don't start a new R session with
  # it as the working directory! i.e., set `open = FALSE`
  usethis::create_package(
    path,
    fields = list(),
    rstudio = TRUE,
    roxygen = args[["roxygen"]] %||% TRUE,
    check_name = args[["check_name"]] %||% TRUE,
    open = FALSE
  )

  # add rust scaffolding to project dir
  use_extendr(
    path,
    crate_name = args[["crate_name"]],
    lib_name = args[["lib_name"]],
    quiet = TRUE,
    overwrite = TRUE,
    edition = args[["edition"]] %||% RUST_EDITION
  )

  invisible(path)
}
