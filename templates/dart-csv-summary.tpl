{
  "id": "dart-csv-summary",
  "lang": "dart",
  "family": "csv-summary",
  "desc": "Dart: summarize a CSV file (rows, columns, numeric min/max/mean)",
  "tags": [
    "csv",
    "summary",
    "stats",
    "describe",
    "table",
    "data",
    "columns",
    "analyze"
  ],
  "untested": true,
  "vars": {
    "path": {
      "default": "data.csv"
    },
    "delimiter": {
      "default": ","
    }
  }
}
---
import 'dart:io';
import 'dart:math';

void main() {
  final delim = {{delimiter|q}};
  final lines = File({{path|q}}).readAsLinesSync().where((l) => l.trim().isNotEmpty).toList();
  final head = lines.first.split(delim);
  final rows = lines.skip(1).map((l) => l.split(delim)).toList();
  print('rows: ${rows.length}');
  print('columns (${head.length}): ${head.join(', ')}');
  for (var i = 0; i < head.length; i++) {
    final vals = rows.where((r) => r.length > i && r[i].isNotEmpty).map((r) => r[i]).toList();
    final nums = vals.map((v) => double.tryParse(v.trim())).whereType<double>().toList();
    if (vals.isNotEmpty && nums.length == vals.length) {
      final mean = nums.reduce((a, b) => a + b) / nums.length;
      print('  ${head[i]}: numeric min=${nums.reduce(min)} max=${nums.reduce(max)} mean=${mean.toStringAsFixed(3)}');
    } else {
      print('  ${head[i]}: text unique=${vals.toSet().length}');
    }
  }
}
