{
  "id": "kt-regex-extract",
  "lang": "kotlin",
  "family": "regex-extract",
  "desc": "Kotlin script: extract regex matches (default: emails) from a file with counts",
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
import java.io.File

val found = Regex({{pattern|q}}).findAll(File({{path|q}}).readText()).map { it.value }.toList()
val counts = found.groupingBy { it }.eachCount()
println("${found.size} matches, ${counts.size} unique")
counts.entries.sortedWith(compareByDescending<Map.Entry<String, Int>> { it.value }.thenBy { it.key })
    .take({{limit}}).forEach { println("%5d  %s".format(it.value, it.key)) }
