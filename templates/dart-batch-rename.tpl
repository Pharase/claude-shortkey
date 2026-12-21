{
  "id": "dart-batch-rename",
  "lang": "dart",
  "family": "batch-rename",
  "desc": "Dart: batch rename files in a folder by text find/replace (dry run by default)",
  "tags": [
    "rename",
    "batch",
    "files",
    "bulk",
    "replace",
    "move",
    "filenames"
  ],
  "untested": true,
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
import 'dart:io';

void main() {
  final dir = Directory({{folder|q}});
  final find = {{find|q}}, repl = {{replace|q}};
  final apply = {{apply}} == 1;
  final files = dir.listSync().whereType<File>().toList()..sort((a, b) => a.path.compareTo(b.path));
  var n = 0;
  for (final f in files) {
    final name = f.uri.pathSegments.last;
    if (find.isEmpty || !name.contains(find)) continue;
    final to = name.replaceAll(find, repl);
    final dest = File('${dir.path}/$to');
    if (dest.existsSync()) {
      print('SKIP (exists) $name -> $to');
      continue;
    }
    print('${apply ? 'RENAMED' : 'would rename'}: $name -> $to');
    if (apply) f.renameSync(dest.path);
    n++;
  }
  print('$n file(s) ${apply ? 'renamed' : 'to rename (dry run; set apply=1)'}');
}
