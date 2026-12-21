{
  "id": "ps-batch-rename",
  "lang": "powershell",
  "family": "batch-rename",
  "desc": "PowerShell: batch rename files in a folder by text find/replace (dry run by default)",
  "tags": [
    "rename",
    "batch",
    "files",
    "bulk",
    "replace",
    "move",
    "filenames"
  ],
  "vars": {
    "folder": {
      "default": "."
    },
    "find": {
      "default": " "
    },
    "replace": {
      "default": "_"
    },
    "apply": {
      "default": 0,
      "type": "int",
      "desc": "1 = rename"
    }
  }
}
---
$find, $repl, $apply = {{find|q}}, {{replace|q}}, ({{apply}} -eq 1)
$n = 0
foreach ($f in Get-ChildItem -LiteralPath {{folder|q}} -File | Sort-Object Name) {
    if (-not $f.Name.Contains($find)) { continue }
    $to = $f.Name.Replace($find, $repl)
    if (Test-Path -LiteralPath (Join-Path $f.DirectoryName $to)) { "SKIP (exists) $($f.Name) -> $to"; continue }
    "$(if ($apply) { 'RENAMED' } else { 'would rename' }): $($f.Name) -> $to"
    if ($apply) { Rename-Item -LiteralPath $f.FullName -NewName $to }
    $n++
}
"$n file(s) $(if ($apply) { 'renamed' } else { 'to rename (dry run; set apply=1)' })"
