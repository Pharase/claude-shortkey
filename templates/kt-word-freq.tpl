{
  "id": "kt-word-freq",
  "lang": "kotlin",
  "family": "word-freq",
  "desc": "Kotlin script: word frequency and text stats for a file",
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
import java.io.File

val text = File({{path|q}}).readText()
val words = Regex("\\p{L}+").findAll(text.lowercase()).map { it.value }.toList()
println("chars=${text.length} lines=${text.lines().size} words=${words.size} unique=${words.toSet().size}")
words.filter { it.length >= {{min_len}} }.groupingBy { it }.eachCount().entries
    .sortedWith(compareByDescending<Map.Entry<String, Int>> { it.value }.thenBy { it.key })
    .take({{top}}).forEach { println("%6d  %s".format(it.value, it.key)) }
