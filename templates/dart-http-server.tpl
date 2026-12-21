{
  "id": "dart-http-server",
  "lang": "dart",
  "family": "http-server",
  "desc": "Dart: JSON HTTP API server (dart:io HttpServer) with /health and in-memory GET/POST",
  "tags": [
    "http",
    "server",
    "api",
    "rest",
    "json",
    "endpoint",
    "backend",
    "serve"
  ],
  "autorun": false,
  "untested": true,
  "vars": {
    "port": {
      "default": 8080,
      "type": "int"
    },
    "resource": {
      "default": "items"
    }
  }
}
---
import 'dart:convert';
import 'dart:io';

Future<void> main() async {
  const port = {{port}};
  final resource = '/' + {{resource|q}};
  final store = <Map<String, dynamic>>[];
  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  print('listening on http://localhost:$port (GET /health, GET/POST $resource)');
  await for (final req in server) {
    final res = req.response..headers.contentType = ContentType.json;
    final path = req.uri.path;
    if (path == '/health') {
      res.write(jsonEncode({'ok': true}));
    } else if (path != resource) {
      res.statusCode = 404;
      res.write(jsonEncode({'error': 'not found'}));
    } else if (req.method == 'GET') {
      res.write(jsonEncode(store));
    } else if (req.method == 'POST') {
      try {
        final item = Map<String, dynamic>.from(jsonDecode(await utf8.decoder.bind(req).join()) as Map);
        item['id'] = store.length + 1;
        store.add(item);
        res.statusCode = 201;
        res.write(jsonEncode(item));
      } catch (_) {
        res.statusCode = 400;
        res.write(jsonEncode({'error': 'send a JSON object'}));
      }
    } else {
      res.statusCode = 405;
      res.write(jsonEncode({'error': 'method not allowed'}));
    }
    await res.close();
  }
}
