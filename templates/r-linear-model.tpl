{
  "id": "r-linear-model",
  "lang": "r",
  "family": "linear-model",
  "desc": "R: fit a linear regression y ~ x on CSV columns and print coefficients and R-squared",
  "tags": [
    "regression",
    "linear",
    "model",
    "lm",
    "fit",
    "statistics",
    "csv",
    "trend",
    "r"
  ],
  "vars": {
    "path": {
      "default": "data.csv"
    },
    "x": {
      "default": "age"
    },
    "y": {
      "default": "score"
    }
  }
}
---
df <- read.csv({{path|q}}, stringsAsFactors = FALSE)
f <- as.formula(paste0("`", {{y|q}}, "` ~ `", {{x|q}}, "`"))
m <- lm(f, data = df)
s <- summary(m)
cat("model:", deparse(f), " n =", nrow(df), "\n")
print(round(coef(s), 4))
cat(sprintf("R-squared = %.4f, adj = %.4f\n", s$r.squared, s$adj.r.squared))
