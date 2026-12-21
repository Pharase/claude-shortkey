{
  "id": "kt-batch-rename",
  "lang": "kotlin",
  "family": "batch-rename",
  "desc": "Kotlin script: batch rename files in a folder by text find/replace (dry run by default)",
  "tags": [
    "rename",
    "batch",
    "files",
    "bulk",
    "replace",
    "move",
    "filenames"
  ],
  "vars": {
    "folder": {
      "default": "."
    },
    "find": {
      "default": " "
    },
    "replace": {
      "default": "_"
    },
    "apply": {
      "default": 0,
      "type": "int",
      "desc": "1 = rename"
    }
  }
}
---
import java.io.File

val find = {{find|q}}
val repl = {{replace|q}}
val apply = {{apply}} == 1
var n = 0
for (f in (File({{folder|q}}).listFiles() ?: emptyArray()).filter { it.isFile }.sortedBy { it.name }) {
    if (find.isEmpty() || !f.name.contains(find)) continue
    val to = File(f.parentFile, f.name.replace(find, repl))
    if (to.exists()) { println("SKIP (exists) ${f.name} -> ${to.name}"); continue }
    println("${if (apply) "RENAMED" else "would rename"}: ${f.name} -> ${to.name}")
    if (apply) f.renameTo(to)
    n++
}
println("$n file(s) ${if (apply) "renamed" else "to rename (dry run; set apply=1)"}")
