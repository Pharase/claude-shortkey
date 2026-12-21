{
  "id": "r-word-freq",
  "lang": "r",
  "family": "word-freq",
  "desc": "R: word frequency and text stats for a file",
  "tags": [
    "word",
    "frequency",
    "count",
    "text",
    "statistics",
    "words",
    "top"
  ],
  "vars": {
    "path": {
      "default": "input.txt"
    },
    "top": {
      "default": 20,
      "type": "int"
    },
    "min_len": {
      "default": 3,
      "type": "int"
    }
  }
}
---
text <- paste(readLines({{path|q}}, warn = FALSE), collapse = "\n")
words <- regmatches(tolower(text), gregexpr("[[:alpha:]]+", tolower(text)))[[1]]
cat(sprintf("chars=%d words=%d unique=%d\n", nchar(text), length(words), length(unique(words))))
counts <- sort(table(words[nchar(words) >= {{min_len}}]), decreasing = TRUE)
for (w in head(names(counts), {{top}})) cat(sprintf("%6d  %s\n", counts[[w]], w))
