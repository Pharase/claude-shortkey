{
  "id": "dart-cli-skeleton",
  "lang": "dart",
  "family": "cli-skeleton",
  "desc": "Dart: command-line tool skeleton (-o/--output, -v, -h) without packages",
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
  "untested": true,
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
import 'dart:io';

Never usage() {
  print('usage: ' + {{name|q}} + ' [-o OUTPUT] [-v] INPUT\n' + {{description|q}});
  exit(0);
}

void main(List<String> args) {
  String? input, output;
  var verbose = false;
  for (var i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '-h':
      case '--help':
        usage();
      case '-v':
      case '--verbose':
        verbose = true;
      case '-o':
      case '--output':
        output = i + 1 < args.length ? args[++i] : null;
      default:
        input = args[i];
    }
  }
  if (input == null) usage();
  final result = File(input).readAsStringSync(); // TODO: transform
  if (output != null) {
    File(output).writeAsStringSync(result);
    if (verbose) stderr.writeln('wrote $output');
  } else {
    stdout.write(result);
  }
}
