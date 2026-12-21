{
  "id": "dart-grep-lines",
  "lang": "dart",
  "family": "grep-lines",
  "desc": "Dart: print lines of a file matching a regex with line numbers",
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
  "untested": true,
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
import 'dart:io';

void main() {
  final re = RegExp({{pattern|q}}, caseSensitive: {{ignore_case}} != 1);
  final lines = File({{path|q}}).readAsLinesSync();
  var hits = 0;
  final out = <String>[];
  for (var i = 0; i < lines.length; i++) {
    if (re.hasMatch(lines[i]) && hits++ < {{limit}}) out.add('${(i + 1).toString().padLeft(6)}: ${lines[i]}');
  }
  print('$hits matching lines of ${lines.length}');
  out.forEach(print);
}
