{
  "id": "kt-dir-tree",
  "lang": "kotlin",
  "family": "dir-tree",
  "desc": "Kotlin script: print a folder as a tree up to a depth",
  "tags": [
    "tree",
    "directory",
    "folder",
    "structure",
    "list",
    "walk",
    "dirs"
  ],
  "vars": {
    "root": {
      "default": "."
    },
    "max_depth": {
      "default": 3,
      "type": "int"
    },
    "show_hidden": {
      "default": 0,
      "type": "int"
    }
  }
}
---
import java.io.File

var count = 0
fun walk(dir: File, prefix: String, depth: Int) {
    if (depth >= {{max_depth}}) return
    val kids = (dir.listFiles() ?: return).filter { {{show_hidden}} == 1 || !it.name.startsWith(".") }.sortedBy { it.name }
    kids.forEachIndexed { i, f ->
        val last = i == kids.lastIndex
        println(prefix + (if (last) "└── " else "├── ") + f.name + (if (f.isDirectory) "/" else ""))
        count++
        if (f.isDirectory) walk(f, prefix + (if (last) "    " else "│   "), depth + 1)
    }
}
println({{root|q}})
walk(File({{root|q}}), "", 0)
println("$count entries")
