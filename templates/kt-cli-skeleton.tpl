{
  "id": "kt-cli-skeleton",
  "lang": "kotlin",
  "family": "cli-skeleton",
  "desc": "Kotlin script: command-line skeleton using args (-o, -v, -h)",
  "tags": [
    "cli",
    "command",
    "line",
    "args",
    "arguments",
    "skeleton",
    "boilerplate",
    "options"
  ],
  "run_args": [
    "--help"
  ],
  "vars": {
    "name": {
      "default": "mytool"
    },
    "description": {
      "default": "Process an input file."
    }
  }
}
---
import java.io.File
import kotlin.system.exitProcess

fun usage(): Nothing {
    println("usage: " + {{name|q}} + " [-o OUTPUT] [-v] INPUT\n" + {{description|q}})
    exitProcess(0)
}
var input: String? = null
var output: String? = null
var verbose = false
var i = 0
while (i < args.size) {
    when (args[i]) {
        "-h", "--help" -> usage()
        "-v", "--verbose" -> verbose = true
        "-o", "--output" -> output = args.getOrNull(++i)
        else -> input = args[i]
    }
    i++
}
val result = File(input ?: usage()).readText() // TODO: transform
output?.let { File(it).writeText(result); if (verbose) System.err.println("wrote $it") } ?: print(result)
