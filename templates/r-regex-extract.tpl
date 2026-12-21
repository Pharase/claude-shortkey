{
  "id": "r-regex-extract",
  "lang": "r",
  "family": "regex-extract",
  "desc": "R: extract regex matches (default: emails) from a file with counts",
  "tags": [
    "regex",
    "extract",
    "match",
    "pattern",
    "email",
    "url",
    "text",
    "parse",
    "log"
  ],
  "vars": {
    "path": {
      "default": "input.txt"
    },
    "pattern": {
      "default": "[\\w.+-]+@[\\w-]+\\.[\\w.]+"
    },
    "limit": {
      "default": 50,
      "type": "int"
    }
  }
}
---
text <- paste(readLines({{path|q}}, warn = FALSE), collapse = "\n")
found <- regmatches(text, gregexpr({{pattern|q}}, text, perl = TRUE))[[1]]
counts <- sort(table(found), decreasing = TRUE)
cat(length(found), "matches,", length(counts), "unique\n")
for (m in head(names(counts), {{limit}})) cat(sprintf("%5d  %s\n", counts[[m]], m))
