{
  "id": "dart-word-freq",
  "lang": "dart",
  "family": "word-freq",
  "desc": "Dart: word frequency and text stats for a file",
  "tags": [
    "word",
    "frequency",
    "count",
    "text",
    "statistics",
    "words",
    "top"
  ],
  "untested": true,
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
import 'dart:io';

void main() {
  final text = File({{path|q}}).readAsStringSync();
  final words = RegExp(r'\p{L}+', unicode: true).allMatches(text.toLowerCase()).map((m) => m[0]!).toList();
  final counts = <String, int>{};
  for (final w in words.where((w) => w.length >= {{min_len}})) {
    counts[w] = (counts[w] ?? 0) + 1;
  }
  print('chars=${text.length} lines=${'\n'.allMatches(text).length} words=${words.length} unique=${words.toSet().length}');
  final sorted = counts.entries.toList()
    ..sort((a, b) => b.value != a.value ? b.value.compareTo(a.value) : a.key.compareTo(b.key));
  for (final e in sorted.take({{top}})) {
    print('${e.value.toString().padLeft(6)}  ${e.key}');
  }
}
