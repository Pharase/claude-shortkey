{
  "id": "ps-regex-extract",
  "lang": "powershell",
  "family": "regex-extract",
  "desc": "PowerShell: extract regex matches (default: emails) from a file with counts",
  "tags": [
    "regex",
    "extract",
    "match",
    "pattern",
    "email",
    "url",
    "text",
    "parse",
    "log"
  ],
  "vars": {
    "path": {
      "default": "input.txt"
    },
    "pattern": {
      "default": "[\\w.+-]+@[\\w-]+\\.[\\w.]+"
    },
    "limit": {
      "default": 50,
      "type": "int"
    }
  }
}
---
$found = @([regex]::Matches((Get-Content -Raw -LiteralPath {{path|q}}), {{pattern|q}}) | ForEach-Object Value)
$groups = @($found | Group-Object -NoElement | Sort-Object @{ Expression = 'Count'; Descending = $true }, Name)
"$($found.Count) matches, $($groups.Count) unique"
$groups | Select-Object -First {{limit}} | ForEach-Object { '{0,5}  {1}' -f $_.Count, $_.Name }
