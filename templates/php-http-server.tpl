{
  "id": "php-http-server",
  "lang": "php",
  "family": "http-server",
  "desc": "PHP: JSON API router for the built-in server (php -S) with /health and GET/POST collection (file-backed)",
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
  "run": [
    "php",
    "-S",
    "127.0.0.1:{{port}}",
    "{file}"
  ],
  "vars": {
    "port": {
      "default": 8080,
      "type": "int"
    },
    "resource": {
      "default": "items"
    }
  }
}
---
<?php
// Start with: php -S 127.0.0.1:{{port}} <this file>
$store_file = sys_get_temp_dir() . "/shortkey_" . {{resource|q}} . ".json";
$store = is_file($store_file) ? json_decode(file_get_contents($store_file), true) : [];
$path = parse_url($_SERVER["REQUEST_URI"], PHP_URL_PATH);
header("Content-Type: application/json");
function reply(int $code, $obj) { http_response_code($code); echo json_encode($obj); exit; }
if ($path === "/health") reply(200, ["ok" => true]);
if ($path !== "/" . {{resource|q}}) reply(404, ["error" => "not found"]);
if ($_SERVER["REQUEST_METHOD"] === "GET") reply(200, $store);
if ($_SERVER["REQUEST_METHOD"] !== "POST") reply(405, ["error" => "method not allowed"]);
$item = json_decode(file_get_contents("php://input") ?: "{}", true);
if (!is_array($item)) reply(400, ["error" => "invalid json"]);
$item["id"] = count($store) + 1;
$store[] = $item;
file_put_contents($store_file, json_encode($store));
reply(201, $item);
