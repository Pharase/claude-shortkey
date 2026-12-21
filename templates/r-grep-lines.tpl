{
  "id": "r-grep-lines",
  "lang": "r",
  "family": "grep-lines",
  "desc": "R: print lines of a file matching a regex with line numbers",
  "tags": [
    "grep",
    "search",
    "lines",
    "filter",
    "file",
    "log",
    "find",
    "text",
    "match",
    "regex"
  ],
  "vars": {
    "path": {
      "default": "input.txt"
    },
    "pattern": {
      "default": "error"
    },
    "ignore_case": {
      "default": 1,
      "type": "int"
    },
    "limit": {
      "default": 100,
      "type": "int"
    }
  }
}
---
lines <- readLines({{path|q}}, warn = FALSE)
idx <- grep({{pattern|q}}, lines, ignore.case = {{ignore_case}} == 1, perl = TRUE)
cat(length(idx), "matching lines of", length(lines), "\n")
for (i in head(idx, {{limit}})) cat(sprintf("%6d: %s\n", i, lines[i]))
