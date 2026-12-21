{
  "id": "rb-http-get",
  "lang": "ruby",
  "family": "http-get",
  "desc": "Ruby: HTTP GET a URL (net/http) and print status and pretty JSON/body",
  "tags": [
    "http",
    "get",
    "fetch",
    "request",
    "url",
    "api",
    "json",
    "ruby"
  ],
  "vars": {
    "url": {
      "default": "https://httpbin.org/get"
    },
    "timeout": {
      "default": 10,
      "type": "int"
    }
  }
}
---
require "net/http"
require "json"
uri = URI({{url|q}})
res = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https",
                      open_timeout: {{timeout}}, read_timeout: {{timeout}}) { |h| h.get(uri.request_uri) }
puts "status: #{res.code} | #{res["content-type"]}"
body = res.body.to_s
body = JSON.pretty_generate(JSON.parse(body)) rescue body
puts body.length > 2000 ? body[0, 2000] + "\n...[truncated]" : body
