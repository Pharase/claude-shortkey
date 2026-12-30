{
  "id": "rb-http-server",
  "lang": "ruby",
  "family": "http-server",
  "desc": "Ruby: minimal JSON HTTP API server using only the socket stdlib (/health, GET/POST collection)",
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
      "default": 4567,
      "type": "int"
    },
    "resource": {
      "default": "items"
    }
  }
}
---
require "socket"
require "json"
store = []
resource = "/" + {{resource|q}}
server = TCPServer.new("127.0.0.1", {{port}})
puts "listening on http://localhost:#{ {{port}} } (GET /health, GET/POST #{resource})"
loop do
  client = server.accept
  method, path = client.gets.to_s.split
  headers = {}
  while (line = client.gets) && line != "\r\n"
    k, v = line.split(":", 2); headers[k.downcase] = v.to_s.strip
  end
  body = client.read(headers["content-length"].to_i)
  code, obj = if path == "/health" then [200, { ok: true }]
              elsif path != resource then [404, { error: "not found" }]
              elsif method == "GET" then [200, store]
              elsif method == "POST"
                begin
                  item = JSON.parse(body.to_s.empty? ? "{}" : body).merge("id" => store.size + 1)
                  store << item; [201, item]
                rescue JSON::ParserError then [400, { error: "invalid json" }]
                end
              else [405, { error: "method not allowed" }]
              end
  out = JSON.generate(obj)
  client.write "HTTP/1.1 #{code} X\r\nContent-Type: application/json\r\nContent-Length: #{out.bytesize}\r\nConnection: close\r\n\r\n#{out}"
  client.close
end
