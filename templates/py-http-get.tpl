{
  "id": "py-http-get",
  "lang": "python",
  "family": "http-get",
  "desc": "HTTP GET a URL; print status and body (pretty JSON when possible)",
  "tags": ["http", "get", "fetch", "request", "url", "api", "download", "web", "json"],
  "vars": {
    "url": {"default": "https://httpbin.org/get", "desc": "URL to fetch"},
    "timeout": {"default": 10, "type": "int"},
    "max_chars": {"default": 2000, "type": "int", "desc": "truncate printed body"}
  }
}
---
import json
import urllib.error
import urllib.request

URL = {{url|q}}
TIMEOUT = {{timeout}}
MAX_CHARS = {{max_chars}}

req = urllib.request.Request(URL, headers={"User-Agent": "claude-shortkey"})
try:
    with urllib.request.urlopen(req, timeout=TIMEOUT) as resp:
        status, ctype = resp.status, resp.headers.get("content-type", "")
        body = resp.read().decode("utf-8", errors="replace")
except urllib.error.HTTPError as e:
    status, ctype = e.code, e.headers.get("content-type", "")
    body = e.read().decode("utf-8", errors="replace")

print("status:", status, "|", ctype)
try:
    body = json.dumps(json.loads(body), indent=2, ensure_ascii=False)
except ValueError:
    pass
print(body[:MAX_CHARS] + ("\n...[truncated]" if len(body) > MAX_CHARS else ""))
