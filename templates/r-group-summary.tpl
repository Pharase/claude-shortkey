{
  "id": "r-group-summary",
  "lang": "r",
  "family": "group-summary",
  "desc": "R: group a CSV by one column and summarize a numeric column (count, mean, min, max)",
  "tags": [
    "group",
    "aggregate",
    "summary",
    "pivot",
    "csv",
    "groupby",
    "statistics",
    "r"
  ],
  "vars": {
    "path": {
      "default": "data.csv"
    },
    "group": {
      "default": "city"
    },
    "value": {
      "default": "score"
    }
  }
}
---
df <- read.csv({{path|q}}, stringsAsFactors = FALSE)
g <- df[[{{group|q}}]]; v <- df[[{{value|q}}]]
res <- do.call(rbind, lapply(split(v, g), function(x)
  data.frame(n = length(x), mean = round(mean(x, na.rm = TRUE), 3), min = min(x, na.rm = TRUE), max = max(x, na.rm = TRUE))))
res <- res[order(-res$n), , drop = FALSE]
cat({{value|q}}, "by", {{group|q}}, "\n")
print(res)
