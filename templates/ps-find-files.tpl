{
  "id": "ps-find-files",
  "lang": "powershell",
  "family": "find-files",
  "desc": "PowerShell: find files by extension and minimum size, largest first",
  "tags": [
    "find",
    "files",
    "search",
    "size",
    "large",
    "walk",
    "directory",
    "folder",
    "list"
  ],
  "vars": {
    "root": {
      "default": "."
    },
    "ext": {
      "default": "",
      "desc": "e.g. log; empty = all"
    },
    "min_kb": {
      "default": 0,
      "type": "int"
    },
    "limit": {
      "default": 20,
      "type": "int"
    }
  }
}
---
$ext = {{ext|q}}.TrimStart('.')
$filter = if ($ext) { "*.$ext" } else { '*' }
$hits = @(Get-ChildItem -LiteralPath {{root|q}} -Recurse -File -Filter $filter -ErrorAction SilentlyContinue |
    Where-Object { $_.Length -ge {{min_kb}} * 1KB } | Sort-Object Length -Descending)
"$($hits.Count) files"
$hits | Select-Object -First {{limit}} | ForEach-Object { '{0,10:N1} KB  {1}' -f ($_.Length / 1KB), (Resolve-Path -Relative $_.FullName) }
