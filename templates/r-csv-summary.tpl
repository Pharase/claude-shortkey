{
  "id": "r-csv-summary",
  "lang": "r",
  "family": "csv-summary",
  "desc": "R: summarize a CSV file (dimensions, column types, summary statistics)",
  "tags": [
    "csv",
    "summary",
    "stats",
    "describe",
    "table",
    "data",
    "columns",
    "analyze"
  ],
  "vars": {
    "path": {
      "default": "data.csv"
    },
    "delimiter": {
      "default": ","
    }
  }
}
---
df <- read.csv({{path|q}}, sep = {{delimiter|q}}, stringsAsFactors = FALSE, check.names = FALSE)
cat("rows:", nrow(df), "\n")
cat("columns (", ncol(df), "): ", paste(names(df), collapse = ", "), "\n", sep = "")
for (col in names(df)) {
  v <- df[[col]]
  if (is.numeric(v)) {
    cat(sprintf("  %s: numeric min=%g max=%g mean=%.4g median=%g NA=%d\n", col,
                min(v, na.rm = TRUE), max(v, na.rm = TRUE), mean(v, na.rm = TRUE), median(v, na.rm = TRUE), sum(is.na(v))))
  } else {
    top <- head(sort(table(v), decreasing = TRUE), 3)
    cat(sprintf("  %s: text unique=%d top=%s\n", col, length(unique(v)), paste(names(top), top, sep = ":", collapse = " ")))
  }
}
