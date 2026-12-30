{
  "id": "ts-http-server",
  "lang": "typescript",
  "family": "http-server",
  "desc": "TypeScript: minimal JSON HTTP API server (node:http) with /health and in-memory GET/POST collection",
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
  "vars": {
    "port": {
      "default": 3000,
      "type": "int"
    },
    "resource": {
      "default": "items"
    }
  }
}
---
import http from "node:http";
const RESOURCE = "/" + {{resource|q}};
const store: Record<string, unknown>[] = [];
const send = (res: http.ServerResponse, code: number, obj: unknown) => {
  res.writeHead(code, { "content-type": "application/json" });
  res.end(JSON.stringify(obj));
};
http.createServer((req, res) => {
  if (req.url === "/health") return send(res, 200, { ok: true });
  if (req.url !== RESOURCE) return send(res, 404, { error: "not found" });
  if (req.method === "GET") return send(res, 200, store);
  if (req.method !== "POST") return send(res, 405, { error: "method not allowed" });
  let raw = "";
  req.on("data", (c) => (raw += c));
  req.on("end", () => {
    try { const item = { ...JSON.parse(raw || "{}"), id: store.length + 1 }; store.push(item); send(res, 201, item); }
    catch { send(res, 400, { error: "invalid json" }); }
  });
}).listen({{port}}, "127.0.0.1", () => console.log(`listening on http://localhost:${ {{port}} } (GET /health, GET/POST ${RESOURCE})`));
