{
  "id": "ps-grep-lines",
  "lang": "powershell",
  "family": "grep-lines",
  "desc": "PowerShell: print lines of a file matching a regex with line numbers (Select-String)",
  "tags": [
    "grep",
    "search",
    "lines",
    "filter",
    "file",
    "log",
    "find",
    "text",
    "match",
    "regex"
  ],
  "vars": {
    "path": {
      "default": "input.txt"
    },
    "pattern": {
      "default": "error"
    },
    "ignore_case": {
      "default": 1,
      "type": "int"
    },
    "limit": {
      "default": 100,
      "type": "int"
    }
  }
}
---
$params = @{ Path = {{path|q}}; Pattern = {{pattern|q}} }
if ({{ignore_case}} -eq 0) { $params.CaseSensitive = $true }
$hits = @(Select-String @params)
$total = @(Get-Content -LiteralPath {{path|q}}).Count
"$($hits.Count) matching lines of $total"
$hits | Select-Object -First {{limit}} | ForEach-Object { '{0,6}: {1}' -f $_.LineNumber, $_.Line }
