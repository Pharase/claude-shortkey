{
  "id": "dart-find-files",
  "lang": "dart",
  "family": "find-files",
  "desc": "Dart: find files by extension and minimum size, largest first",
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
  "untested": true,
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
import 'dart:io';

void main() {
  final ext = ({{ext|q}} as String).replaceFirst(RegExp(r'^\.'), '');
  final hits = <MapEntry<int, String>>[];
  for (final e in Directory({{root|q}}).listSync(recursive: true, followLinks: false)) {
    if (e is! File) continue;
    if (ext.isNotEmpty && !e.path.endsWith('.$ext')) continue;
    final size = e.lengthSync();
    if (size >= {{min_kb}} * 1024) hits.add(MapEntry(size, e.path));
  }
  hits.sort((a, b) => b.key.compareTo(a.key));
  print('${hits.length} files');
  for (final h in hits.take({{limit}})) {
    print('${(h.key / 1024).toStringAsFixed(1).padLeft(10)} KB  ${h.value}');
  }
}
