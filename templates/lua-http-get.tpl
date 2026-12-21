{
  "id": "lua-http-get",
  "lang": "lua",
  "family": "http-get",
  "desc": "Lua: HTTP GET a URL through the curl command; print status and body",
  "tags": [
    "http",
    "get",
    "fetch",
    "request",
    "url",
    "api",
    "download",
    "web",
    "lua",
    "curl"
  ],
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
local url = {{url|q}}
local cmd = string.format("curl -s -m %d -w '\n__STATUS__%%{http_code}' %q", {{timeout}}, url)
local p = assert(io.popen(cmd))
local out = p:read("a")
p:close()
local body, status = out:match("^(.*)\n__STATUS__(%d+)$")
print("status: " .. (status or "?"))
body = body or out
local max = {{max_chars}}
print(#body > max and body:sub(1, max) .. "\n...[truncated]" or body)
