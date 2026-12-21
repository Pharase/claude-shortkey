{
  "id": "kt-csv-summary",
  "lang": "kotlin",
  "family": "csv-summary",
  "desc": "Kotlin script: summarize a CSV file (rows, columns, numeric min/max/mean)",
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
import java.io.File

val lines = File({{path|q}}).readLines().filter { it.isNotBlank() }
val delim = {{delimiter|q}}
val head = lines.first().split(delim)
val rows = lines.drop(1).map { it.split(delim) }
println("rows: ${rows.size}")
println("columns (${head.size}): ${head.joinToString(", ")}")
head.forEachIndexed { i, col ->
    val vals = rows.mapNotNull { it.getOrNull(i) }.filter { it.isNotEmpty() }
    val nums = vals.mapNotNull { it.trim().toDoubleOrNull() }
    if (vals.isNotEmpty() && nums.size == vals.size)
        println("  $col: numeric min=${nums.min()} max=${nums.max()} mean=${"%.3f".format(nums.average())}")
    else println("  $col: text unique=${vals.toSet().size}")
}
