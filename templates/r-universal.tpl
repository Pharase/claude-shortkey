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
  {{body|indent2}}
}

tryCatch(main(commandArgs(trailingOnly = TRUE)), error = function(e) {
  message("error: ", conditionMessage(e))
  quit(status = 1)
})
