{
  "id": "r-cli-skeleton",
  "lang": "r",
  "family": "cli-skeleton",
  "desc": "R: Rscript command-line skeleton with commandArgs (-o, -v, -h)",
  "tags": [
    "cli",
    "command",
    "line",
    "args",
    "arguments",
    "skeleton",
    "boilerplate",
    "options",
    "rscript"
  ],
  "run_args": [
    "--help"
  ],
  "vars": {
    "name": {
      "default": "mytool"
    },
    "description": {
      "default": "Process an input file."
    }
  }
}
---
args <- commandArgs(trailingOnly = TRUE)
usage <- function() {
  cat("usage:", {{name|q}}, "[-o OUTPUT] [-v] INPUT\n", {{description|q}}, "\n")
  quit(status = 0)
}
input <- NULL; output <- NULL; verbose <- FALSE
i <- 1
while (i <= length(args)) {
  a <- args[i]
  if (a %in% c("-h", "--help")) usage()
  else if (a %in% c("-v", "--verbose")) verbose <- TRUE
  else if (a %in% c("-o", "--output")) { i <- i + 1; output <- args[i] }
  else input <- a
  i <- i + 1
}
if (is.null(input)) usage()
result <- readLines(input, warn = FALSE)  # TODO: transform
if (!is.null(output)) {
  writeLines(result, output)
  if (verbose) message("wrote ", output)
} else writeLines(result)
