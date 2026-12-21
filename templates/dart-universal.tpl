{
  "id": "dart-universal",
  "lang": "dart",
  "desc": "Dart universal skeleton: dart:io/convert imports, readText/writeText, async run(args) with error handling",
  "tags": [
    "universal",
    "skeleton",
    "boilerplate",
    "main",
    "program",
    "starter",
    "generic",
    "dart"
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
      "default": "print('args: ${args.length}');",
      "desc": "the core logic; args = command-line arguments"
    }
  }
}
---
// {{summary}}
// ignore_for_file: unused_import, unused_element
import 'dart:convert';
import 'dart:io';
{{imports}}

String readText(String p) => File(p).readAsStringSync();
void writeText(String p, String text) => File(p).writeAsStringSync(text);

{{helpers}}

Future<void> run(List<String> args) async {
  // BODY: write only the core logic here. In scope: args (List<String>), readText(p), writeText(p, s), dart:io, dart:convert; await is allowed.
  // VARS: body (required), imports and helpers (optional). Everything else stays as is.
  // RETURNS: print results to stdout; errors are caught and exit with code 1.
  {{body|indent2}}
}

Future<void> main(List<String> args) async {
  try {
    await run(args);
  } catch (e) {
    stderr.writeln('error: $e');
    exit(1);
  }
}
