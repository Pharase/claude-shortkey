{
  "id": "kt-universal",
  "lang": "kotlin",
  "desc": "Kotlin script universal skeleton: java.io imports, readText/writeText, run(args) with error handling",
  "tags": [
    "universal",
    "skeleton",
    "boilerplate",
    "main",
    "program",
    "starter",
    "generic",
    "kotlin"
  ],
  "family": "universal",
  "universal": true,
  "vars": {
    "summary": {
      "default": "Universal program",
      "desc": "one line, shown as a comment"
    },
    "imports": {
      "default": "",
      "desc": "extra imports/includes, one per line"
    },
    "helpers": {
      "default": "",
      "desc": "extra functions or types"
    },
    "body": {
      "default": "println(\"args: ${args.size}\")",
      "desc": "the core logic; args = command-line arguments"
    }
  }
}
---
// {{summary}}
import java.io.File
import kotlin.system.exitProcess
{{imports}}

fun readText(p: String): String = File(p).readText()
fun writeText(p: String, text: String) = File(p).writeText(text)

{{helpers}}

fun run(args: Array<String>) {
    // BODY: write only the core logic here. In scope: args (Array<String>), readText(p), writeText(p, s), File; throw to fail.
    // VARS: body (required), imports and helpers (optional). Everything else stays as is.
    // RETURNS: print results to stdout; errors are caught and exit with code 1.
    {{body|indent4}}
}

try {
    run(args)
} catch (e: Exception) {
    System.err.println("error: ${e.message}")
    exitProcess(1)
}
