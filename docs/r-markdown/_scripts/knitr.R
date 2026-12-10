path <- commandArgs(trailingOnly = TRUE)[1]

# select files -----------------------------------------------------------
src <- file.path("r-markdown", path)
if (!file.exists(src)) {
  stop("Path not found: ", src, call. = FALSE)
}

files <- if (dir.exists(src)) {
  out <- file.path(src, list.files(src, pattern = "\\.qmd$", recursive = TRUE))
  # only render blog posts when path is a blog post folder
  if (!grepl("^blog/[^./]", path)) {
    out <- out[!grepl("blog/.+/", out)]
  }
  out
} else {
  src
}

# setup knitr ------------------------------------------------------------
library(rextendr)

set_rust_chunks <- function(package, file, roxygen = FALSE) {
  rust <- readLines(file.path("packages", package, "src/rust/src", file))
  if (!roxygen) {
    rust <- rust[!grepl("^\\s*///", rust)]
  }
  knitr::read_chunk(lines = sub("^//\\s*(-{4,})", "## \\1", rust))
}

knitr::render_markdown()

# silence warning about unregistered rust engine (can remove this when rust engine reaches knitr)
knitr::knit_engines$set(rust = function(options) {
  knitr::engine_output(options, options$code, "")
})

# set render directory to project root (location of justfile)
knitr::opts_knit$set(root.dir = getwd())

# knitr post-processing
knitr::knit_hooks$set(document = function(x) {
  x <- strsplit(paste(x, collapse = "\n"), "\n")[[1]]

  # wrap code blocks with filenames in '<div class="code-with-filename"> ... </div>'
  rx <- '^```\\s*\\{?\\.?([\\w-]+)\\s*\\{?filename="([^"]+)"\\}?\\s*$'
  dx <- '<div class="code-with-filename">\n\n**\\2**\n\n``` \\1'
  for (i in rev(grep(rx, x, perl = TRUE))) {
    end <- i + grep("^```\\s*$", x[-seq_len(i)])[1]
    x[end] <- "```\n\n</div>"
    x[i] <- sub(rx, dx, x[i], perl = TRUE)
  }

  # collapse runs of blank lines
  gsub("\n{3,}", "\n\n", paste(x, collapse = "\n"))
})

knitr::opts_chunk$set(
  comment = "",
  "class-output" = "output",
  "class-error" = "output",
  "class-warning" = "output",
  "class-message" = "output"
)

options(knitr.progress.simple = TRUE)

# render -----------------------------------------------------------------
for (file in files) {
  output <- xfun::with_ext(sub("^r-markdown", "content", file), "md")
  dir.create(dirname(output), recursive = TRUE, showWarnings = FALSE)
  knitr::knit(file, output, envir = new.env())
}
