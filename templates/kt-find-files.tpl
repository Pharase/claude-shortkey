{
  "id": "kt-find-files",
  "lang": "kotlin",
  "family": "find-files",
  "desc": "Kotlin script: find files by extension and minimum size, largest first",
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
    "ext": {
      "default": "",
      "desc": "e.g. log; empty = all"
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
import java.io.File

val ext = {{ext|q}}.removePrefix(".")
val hits = File({{root|q}}).walkTopDown()
    .onEnter { it.name != ".git" && it.name != "build" && it.name != "node_modules" }
    .filter { it.isFile && (ext.isEmpty() || it.extension == ext) && it.length() >= {{min_kb}} * 1024L }
    .sortedByDescending { it.length() }.toList()
println("${hits.size} files")
hits.take({{limit}}).forEach { println("%10.1f KB  %s".format(it.length() / 1024.0, it.path)) }
