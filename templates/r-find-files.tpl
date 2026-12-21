{
  "id": "r-find-files",
  "lang": "r",
  "family": "find-files",
  "desc": "R: find files by regex name pattern and minimum size, largest first",
  "tags": [
    "find",
    "files",
    "search",
    "size",
    "large",
    "walk",
    "directory",
    "folder",
    "list"
  ],
  "vars": {
    "root": {
      "default": "."
    },
    "pattern": {
      "default": "",
      "desc": "regex on file name, e.g. \\\\.log$"
    },
    "min_kb": {
      "default": 0,
      "type": "int"
    },
    "limit": {
      "default": 20,
      "type": "int"
    }
  }
}
---
pat <- {{pattern|q}}
files <- list.files({{root|q}}, pattern = if (nzchar(pat)) pat else NULL, recursive = TRUE, full.names = TRUE)
sizes <- file.size(files)
keep <- !is.na(sizes) & sizes >= {{min_kb}} * 1024
hits <- data.frame(kb = sizes[keep] / 1024, path = files[keep])
hits <- hits[order(-hits$kb), ]
cat(nrow(hits), "files\n")
for (i in seq_len(min({{limit}}, nrow(hits)))) cat(sprintf("%10.1f KB  %s\n", hits$kb[i], hits$path[i]))
