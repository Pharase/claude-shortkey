{
  "id": "dart-json-query",
  "lang": "dart",
  "family": "json-query",
  "desc": "Dart: read a JSON file and print the value at a dotted path (items.0.name, items.*.id)",
  "tags": [
    "json",
    "query",
    "read",
    "parse",
    "path",
    "extract",
    "jq",
    "value"
  ],
  "untested": true,
  "vars": {
    "path": {
      "default": "data.json"
    },
    "query": {
      "default": "items.0.name"
    }
  }
}
---
import 'dart:convert';
import 'dart:io';

dynamic getPath(dynamic node, List<String> parts) {
  if (parts.isEmpty) return node;
  final head = parts.first, rest = parts.sublist(1);
  if (head == '*') {
    final items = node is Map ? node.values.toList() : node as List;
    return items.map((x) => getPath(x, rest)).toList();
  }
  return getPath(node is List ? node[int.parse(head)] : node[head], rest);
}

void main() {
  final data = jsonDecode(File({{path|q}}).readAsStringSync());
  final parts = ({{query|q}} as String).split('.').where((p) => p.isNotEmpty).toList();
  print(const JsonEncoder.withIndent('  ').convert(getPath(data, parts)));
}
