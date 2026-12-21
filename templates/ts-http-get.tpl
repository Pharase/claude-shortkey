{
  "id": "ts-http-get",
  "lang": "typescript",
  "family": "http-get",
  "desc": "TypeScript: fetch a URL and print status and pretty JSON/body",
  "tags": [
    "http",
    "get",
    "fetch",
    "request",
    "url",
    "api",
    "json",
    "typescript"
  ],
  "vars": {
    "url": {
      "default": "https://httpbin.org/get"
    },
    "timeout_ms": {
      "default": 10000,
      "type": "int"
    }
  }
}
---
const URL_: string = {{url|q}};
const res = await fetch(URL_, { signal: AbortSignal.timeout({{timeout_ms}}) });
const text = await res.text();
console.log("status:", res.status, "|", res.headers.get("content-type"));
let out = text;
try { out = JSON.stringify(JSON.parse(text), null, 2); } catch {}
console.log(out.length > 2000 ? out.slice(0, 2000) + "\n...[truncated]" : out);
