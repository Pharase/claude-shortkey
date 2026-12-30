{
  "id": "ps-http-server",
  "lang": "powershell",
  "family": "http-server",
  "desc": "PowerShell: JSON HTTP API server (HttpListener) with /health and in-memory GET/POST",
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
      "default": 8080,
      "type": "int"
    },
    "resource": {
      "default": "items"
    }
  }
}
---
$port = {{port}}
$resource = '/' + {{resource|q}}
$store = [System.Collections.Generic.List[object]]::new()
$listener = [System.Net.HttpListener]::new()
$listener.Prefixes.Add("http://localhost:$port/")
$listener.Prefixes.Add("http://127.0.0.1:$port/")
$listener.Start()
"listening on http://localhost:$port (GET /health, GET/POST $resource)"
while ($listener.IsListening) {
    $ctx = $listener.GetContext()
    $req, $res = $ctx.Request, $ctx.Response
    $path = $req.Url.AbsolutePath
    if ($path -eq '/health') { $code, $body = 200, '{"ok":true}' }
    elseif ($path -ne $resource) { $code, $body = 404, '{"error":"not found"}' }
    elseif ($req.HttpMethod -eq 'GET') { $code, $body = 200, (ConvertTo-Json -InputObject @($store) -Depth 20 -Compress) }
    elseif ($req.HttpMethod -eq 'POST') {
        try {
            $item = [System.IO.StreamReader]::new($req.InputStream).ReadToEnd() | ConvertFrom-Json -AsHashtable
            $item['id'] = $store.Count + 1
            $store.Add($item)
            $code, $body = 201, ($item | ConvertTo-Json -Depth 20 -Compress)
        } catch { $code, $body = 400, '{"error":"send a JSON object"}' }
    }
    else { $code, $body = 405, '{"error":"method not allowed"}' }
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($body)
    $res.StatusCode = $code
    $res.ContentType = 'application/json'
    $res.OutputStream.Write($bytes, 0, $bytes.Length)
    $res.Close()
}
