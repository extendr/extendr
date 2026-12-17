withr::local_options(
  usethis.quiet = TRUE,
  .local_envir = teardown_env()
)

# use local extendr-api from the monorepo if available, otherwise git
local_extendr_api <- Sys.getenv("REXTENDR_EXTENDR_API_PATH")
extendr_deps <- list(
  `extendr-api` = if (nzchar(local_extendr_api)) {
    list(path = normalizePath(local_extendr_api, winslash = "/"))
  } else {
    list(git = "https://github.com/extendr/extendr")
  }
)

options(
  rextendr.extendr_deps = extendr_deps,
  rextendr.extendr_dev_deps = extendr_deps
)
