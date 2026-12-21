{
  "id": "r-plot-csv",
  "lang": "r",
  "family": "plot-csv",
  "desc": "R: draw a scatter or line chart of two CSV columns to a PNG file",
  "tags": [
    "plot",
    "chart",
    "graph",
    "csv",
    "png",
    "scatter",
    "line",
    "visualize",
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
    },
    "type": {
      "default": "p",
      "desc": "p = points, l = line, b = both"
    },
    "out": {
      "default": "chart.png"
    }
  }
}
---
df <- read.csv({{path|q}}, stringsAsFactors = FALSE)
out <- {{out|q}}
ok <- tryCatch({ png(out, width = 900, height = 600, type = "cairo"); TRUE }, error = function(e) FALSE)
if (!ok) { out <- sub("\\.png$", ".pdf", out); pdf(out, width = 9, height = 6) }
d <- df[order(df[[{{x|q}}]]), ]
plot(d[[{{x|q}}]], d[[{{y|q}}]], type = {{type|q}}, pch = 19, col = "steelblue",
     xlab = {{x|q}}, ylab = {{y|q}}, main = paste({{y|q}}, "by", {{x|q}}))
grid()
invisible(dev.off())
cat("wrote", out, "(", nrow(d), "points )\n")
