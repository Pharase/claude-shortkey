{
  "id": "js-fetch-json",
  "lang": "javascript",
  "family": "http-get",
  "desc": "Node fetch a URL (GET/POST JSON) and print status and pretty body",
  "tags": ["http", "fetch", "get", "post", "request", "api", "json", "url", "node"],
  "vars": {
    "url": {"default": "https://httpbin.org/get"},
    "method": {"default": "GET"},
    "body": {"default": null, "desc": "object sent as JSON (POST/PUT)"},
    "timeout_ms": {"default": 10000, "type": "int"}
  }
}
---
const URL = {{url|q}};
const METHOD = {{method|q}};
const BODY = {{body|json}};
const TIMEOUT_MS = {{timeout_ms}};

const res = await fetch(URL, {
  method: METHOD,
  headers: BODY ? { "content-type": "application/json" } : {},
  body: BODY ? JSON.stringify(BODY) : undefined,
  signal: AbortSignal.timeout(TIMEOUT_MS),
});
const text = await res.text();
console.log("status:", res.status, "|", res.headers.get("content-type"));
let out = text;
try { out = JSON.stringify(JSON.parse(text), null, 2); } catch {}
console.log(out.length > 2000 ? out.slice(0, 2000) + "\n...[truncated]" : out);
