main <- function(
  out_dir = "../docs/r-markdown/rextendr",
  img_dir = "../docs/static/rextendr/images"
) {
  index_file <- tempfile(fileext = ".json")

  cli::cli_progress_step("Converting Rd files to qmd in {.path {out_dir}}")
  invisible(processx::run(
    "rd2qmd",
    args = c(
      c("convert", "man", "-o", out_dir, "--topic-index", index_file),
      rbind("--r-lib-path", .libPaths())
    )
  ))

  # zola moves static/rextendr/images to rextendr/images, so the doc pages in
  # rextendr/ can use relative links
  cli::cli_progress_step("Copying images to {.path {img_dir}}")
  dir.create(img_dir, recursive = TRUE, showWarnings = FALSE)
  invisible(file.copy(list.files("man/figures", full.names = TRUE), img_dir))

  index <- jsonlite::fromJSON(index_file)[["topics"]]

  cli::cli_progress_step("Formatting {nrow(index)} qmd files for Zola")
  for (i in seq_len(nrow(index))) {
    fn <- file.path(out_dir, index[["file"]][i])

    header <- with(index[i, ], {
      c(
        "---",
        sprintf("title: %s", title),
        sprintf("slug: %s", name),
        sprintf("weight: %s", i),
        "extra:",
        sprintf("  functions: [%s]", paste(aliases[[1]], collapse = ", ")),
        sprintf("  sources: [%s]", paste(source_files[[1]], collapse = ", ")),
        if (!is.na(lifecycle)) sprintf("  lifecycle: %s", lifecycle),
        "---",
        ""
      )
    })

    body <- readLines(fn)
    body <- body[-seq_len(which(body == "## Description") + 1)]

    # move images to parent dir
    body <- gsub(
      "(!\\[.*?\\]\\()((?!images/)[^)]+\\))",
      "\\1../images/\\2",
      body,
      perl = TRUE
    )

    writeLines(c(header, body), fn)
  }
}

main()
