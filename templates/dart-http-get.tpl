{
  "id": "dart-http-get",
  "lang": "dart",
  "family": "http-get",
  "desc": "Dart: HTTP GET a URL with dart:io HttpClient; print status and pretty JSON/body",
  "tags": [
    "http",
    "get",
    "fetch",
    "request",
    "url",
    "api",
    "download",
    "web",
    "dart"
  ],
  "untested": true,
  "vars": {
    "url": {
      "default": "https://httpbin.org/get"
    },
    "timeout": {
      "default": 10,
      "type": "int"
    },
    "max_chars": {
      "default": 2000,
      "type": "int"
    }
  }
}
---
import 'dart:convert';
import 'dart:io';

Future<void> main() async {
  final client = HttpClient()..connectionTimeout = Duration(seconds: {{timeout}});
  final req = await client.getUrl(Uri.parse({{url|q}}));
  req.headers.set('user-agent', 'claude-shortkey');
  final res = await req.close();
  var body = await res.transform(utf8.decoder).join();
  client.close();
  print('status: ${res.statusCode} | ${res.headers.contentType}');
  try {
    body = const JsonEncoder.withIndent('  ').convert(jsonDecode(body));
  } on FormatException {
    // not JSON: print as is
  }
  const max = {{max_chars}};
  print(body.length > max ? '${body.substring(0, max)}\n...[truncated]' : body);
}
