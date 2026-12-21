{
  "id": "dart-regex-extract",
  "lang": "dart",
  "family": "regex-extract",
  "desc": "Dart: extract regex matches (default: emails) from a file with counts",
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
  "untested": true,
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
import 'dart:io';

void main() {
  final found = RegExp({{pattern|q}}).allMatches(File({{path|q}}).readAsStringSync()).map((m) => m[0]!).toList();
  final counts = <String, int>{};
  for (final m in found) {
    counts[m] = (counts[m] ?? 0) + 1;
  }
  print('${found.length} matches, ${counts.length} unique');
  final sorted = counts.entries.toList()
    ..sort((a, b) => b.value != a.value ? b.value.compareTo(a.value) : a.key.compareTo(b.key));
  for (final e in sorted.take({{limit}})) {
    print('${e.value.toString().padLeft(5)}  ${e.key}');
  }
}
