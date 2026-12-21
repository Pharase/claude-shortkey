{
  "id": "ps-http-get",
  "lang": "powershell",
  "family": "http-get",
  "desc": "PowerShell: HTTP GET a URL and print status and pretty JSON/body",
  "tags": [
    "http",
    "get",
    "fetch",
    "request",
    "url",
    "api",
    "download",
    "web",
    "powershell",
    "pwsh"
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
$res = Invoke-WebRequest -Uri {{url|q}} -TimeoutSec {{timeout}} -SkipHttpErrorCheck -UseBasicParsing
"status: $($res.StatusCode) | $($res.Headers['Content-Type'])"
$body = [string]$res.Content
try { $body = $body | ConvertFrom-Json | ConvertTo-Json -Depth 20 } catch { }
if ($body.Length -gt {{max_chars}}) { $body.Substring(0, {{max_chars}}) + "`n...[truncated]" } else { $body }
