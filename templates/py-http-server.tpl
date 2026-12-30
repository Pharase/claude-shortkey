{
  "id": "py-http-server",
  "lang": "python",
  "family": "http-server",
  "desc": "Minimal JSON HTTP API server (stdlib) with GET /health and an in-memory GET/POST collection",
  "tags": ["http", "server", "api", "rest", "json", "endpoint", "backend", "web", "serve"],
  "autorun": false,
  "vars": {
    "port": {"default": 8000, "type": "int"},
    "resource": {"default": "items", "desc": "collection name, served at /<resource>"}
  }
}
---
import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PORT = {{port}}
RESOURCE = "/" + {{resource|q}}
store = []


class Handler(BaseHTTPRequestHandler):
    def reply(self, code, obj):
        body = json.dumps(obj).encode()
        self.send_response(code)
        self.send_header("content-type", "application/json")
        self.send_header("content-length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path == "/health":
            return self.reply(200, {"ok": True})
        if self.path == RESOURCE:
            return self.reply(200, store)
        self.reply(404, {"error": "not found"})

    def do_POST(self):
        if self.path != RESOURCE:
            return self.reply(404, {"error": "not found"})
        n = int(self.headers.get("content-length", 0))
        try:
            item = json.loads(self.rfile.read(n) or b"{}")
        except ValueError:
            return self.reply(400, {"error": "invalid json"})
        item["id"] = len(store) + 1
        store.append(item)
        self.reply(201, item)


print(f"listening on http://localhost:{PORT}  (GET /health, GET/POST {RESOURCE})")
ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
