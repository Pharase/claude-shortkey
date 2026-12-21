{
  "id": "r-universal",
  "lang": "r",
  "desc": "R universal skeleton: read/write helpers, main(args) wrapped in tryCatch with exit status",
  "tags": [
    "universal",
    "skeleton",
    "boilerplate",
    "main",
    "program",
    "starter",
    "generic",
    "r"
  ],
  "family": "universal",
  "universal": true,
  "vars": {
    "summary": {
      "default": "Universal program",
      "desc": "one line, shown as a comment"
    },
    "imports": {
      "default": "",
      "desc": "extra imports/includes, one per line"
    },
    "helpers": {
      "default": "",
      "desc": "extra functions or types"
    },
    "body": {
      "default": "cat(\"args:\", length(args), \"\\n\")",
      "desc": "the core logic; args = command-line arguments"
    }
  }
}
---
# {{summary}}
{{imports}}

read_text <- function(path) paste(readLines(path, warn = FALSE), collapse = "\n")
write_text <- function(path, text) writeLines(text, path)

{{helpers}}

main <- function(args) {
  # BODY: write only the core logic here. In scope: args (character vector), read_text(path), write_text(path, text); stop() to fail.
  # VARS: body (required), imports and helpers (optional). Everything else stays as is.
  # RETURNS: print results to stdout; errors are caught and exit with code 1.
  {{body|indent2}}
}

tryCatch(main(commandArgs(trailingOnly = TRUE)), error = function(e) {
  message("error: ", conditionMessage(e))
  quit(status = 1)
})
