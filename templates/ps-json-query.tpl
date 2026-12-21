{
  "id": "ps-json-query",
  "lang": "powershell",
  "family": "json-query",
  "desc": "PowerShell: read a JSON file and print the value at a dotted path (items.0.name, items.*.id)",
  "tags": [
    "json",
    "query",
    "read",
    "parse",
    "path",
    "extract",
    "jq",
    "value"
  ],
  "vars": {
    "path": {
      "default": "data.json"
    },
    "query": {
      "default": "items.0.name"
    }
  }
}
---
function Get-PathValue($node, [string[]]$parts) {
    if ($parts.Count -eq 0) { return ,$node }
    $head, $rest = $parts[0], @($parts | Select-Object -Skip 1)
    if ($head -eq '*') {
        $items = if ($node -is [System.Collections.IList]) { $node } else { $node.PSObject.Properties.Value }
        return ,@($items | ForEach-Object { Get-PathValue $_ $rest })
    }
    if ($node -is [System.Collections.IList]) { return Get-PathValue $node[[int]$head] $rest }
    return Get-PathValue $node.$head $rest
}
$data = Get-Content -Raw -LiteralPath {{path|q}} | ConvertFrom-Json
$parts = @({{query|q}}.Split('.', [System.StringSplitOptions]::RemoveEmptyEntries))
Get-PathValue $data $parts | ConvertTo-Json -Depth 20
