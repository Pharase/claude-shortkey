{
  "id": "php-http-get",
  "lang": "php",
  "family": "http-get",
  "desc": "PHP: HTTP GET a URL and print status and pretty JSON/body",
  "tags": [
    "http",
    "get",
    "fetch",
    "request",
    "url",
    "api",
    "json",
    "php"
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
<?php
$ctx = stream_context_create(["http" => ["timeout" => {{timeout}}, "ignore_errors" => true,
                                         "header" => "User-Agent: claude-shortkey\r\n"]]);
$body = file_get_contents({{url|q}}, false, $ctx);
$status = $http_response_header[0] ?? "no response";
echo "status: $status\n";
$json = json_decode((string)$body, true);
$out = $json !== null ? json_encode($json, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE) : (string)$body;
echo strlen($out) > 2000 ? substr($out, 0, 2000) . "\n...[truncated]\n" : $out . "\n";
