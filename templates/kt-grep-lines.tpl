{
  "id": "kt-grep-lines",
  "lang": "kotlin",
  "family": "grep-lines",
  "desc": "Kotlin script: print lines of a file matching a regex with line numbers",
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
import java.io.File

val re = if ({{ignore_case}} == 1) Regex({{pattern|q}}, RegexOption.IGNORE_CASE) else Regex({{pattern|q}})
val lines = File({{path|q}}).readLines()
val hits = lines.withIndex().filter { re.containsMatchIn(it.value) }
println("${hits.size} matching lines of ${lines.size}")
hits.take({{limit}}).forEach { println("%6d: %s".format(it.index + 1, it.value)) }
