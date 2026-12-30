{
  "id": "js-http-server",
  "lang": "javascript",
  "family": "http-server",
  "desc": "Minimal Node JSON HTTP API server (no deps) with /health and an in-memory GET/POST collection",
  "tags": ["http", "server", "api", "rest", "json", "node", "endpoint", "backend", "serve"],
  "autorun": false,
  "vars": {
    "port": {"default": 3000, "type": "int"},
    "resource": {"default": "items"}
  }
}
---
import http from "node:http";

const PORT = {{port}};
const RESOURCE = "/" + {{resource|q}};
const store = [];

const send = (res, code, obj) => {
  res.writeHead(code, { "content-type": "application/json" });
  res.end(JSON.stringify(obj));
};

http.createServer((req, res) => {
  if (req.method === "GET" && req.url === "/health") return send(res, 200, { ok: true });
  if (req.url !== RESOURCE) return send(res, 404, { error: "not found" });
  if (req.method === "GET") return send(res, 200, store);
  if (req.method === "POST") {
    let raw = "";
    req.on("data", (c) => (raw += c));
    req.on("end", () => {
      try {
        const item = { ...JSON.parse(raw || "{}"), id: store.length + 1 };
        store.push(item);
        send(res, 201, item);
      } catch { send(res, 400, { error: "invalid json" }); }
    });
    return;
  }
  send(res, 405, { error: "method not allowed" });
}).listen(PORT, "127.0.0.1", () => console.log(`listening on http://localhost:${PORT} (GET /health, GET/POST ${RESOURCE})`));
