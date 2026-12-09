manual <- "../rextendr/man"
out_dir <- "r-markdown/rextendr"
index_file <- tempfile(fileext = ".json")

# convert rd to qmd
out <- processx::run(
  "rd2qmd",
  args = c(
    manual,
    c("-o", out_dir),
    c("--topic-index", index_file),
    c("--quarto-code-blocks", "true"),
    "--no-frontmatter"
  ),
  echo = FALSE
)

# copy images to zola's static assets folder. zola moves these to
# rextendr/images, so the doc pages in rextendr/ can use relative links
if (!dir.exists("static/rextendr/images")) {
  dir.create("static/rextendr/images", recursive = TRUE)
}

fn <- list.files(file.path(manual, "figures"), full.names = TRUE)
invisible(file.copy(fn, to = "static/rextendr/images"))

# process qmd to render to zola's commonmark
index <- jsonlite::fromJSON(index_file)[["topics"]]

for (i in seq_len(nrow(index))) {
  fn <- file.path(out_dir, index[["file"]][i])

  # yaml frontmatter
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
  j <- which(body == "## Description")
  body <- body[-seq_len(j + 1)]

  # move images to parent dir
  body <- gsub(
    "(!\\[.*?\\]\\()((?!images/)[^)]+\\))",
    "\\1../images/\\2",
    body,
    perl = TRUE
  )

  # point cross-references at zola internal links
  body <- gsub(
    "\\]\\(([\\w.-]+)\\.qmd",
    "](@/rextendr/\\1.md",
    body,
    perl = TRUE
  )

  # for argument section, convert unordered list to definition list
  j <- grep("- - Argument", body)[1]
  if (!is.na(j)) {
    body <- body[-c(j, j + 1L)]
  }
  body <- sub("^- - (.+)$", "\\1", body)
  body <- sub("^ {2}- (.+)$", ":   \\1", body)
  body <- sub(
    "^::: \\{\\.list-table.*\\}$",
    "<div class=\"argument-list\">",
    body
  )
  body <- sub("^:::$", "</div>", body)
  body <- sub(" header-rows=\"1\"", "", body)

  writeLines(c(header, body), fn)
}
