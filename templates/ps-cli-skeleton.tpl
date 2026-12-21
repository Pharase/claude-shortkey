{
  "id": "ps-cli-skeleton",
  "lang": "powershell",
  "family": "cli-skeleton",
  "desc": "PowerShell: script skeleton with a param block (-InputPath, -Output, -Verbose, -Help)",
  "tags": [
    "cli",
    "command",
    "line",
    "args",
    "arguments",
    "skeleton",
    "boilerplate",
    "options",
    "param"
  ],
  "run_args": [
    "-Help"
  ],
  "vars": {
    "name": {
      "default": "mytool"
    },
    "description": {
      "default": "Process an input file."
    }
  }
}
---
[CmdletBinding()]
param(
    [Parameter(Position = 0)][string]$InputPath,
    [string]$Output,
    [switch]$Help
)
if ($Help -or -not $InputPath) {
    "usage: " + {{name|q}} + " <InputPath> [-Output file] [-Verbose]"
    {{description|q}}
    exit 0
}
$result = Get-Content -Raw -LiteralPath $InputPath  # TODO: transform
if ($Output) {
    Set-Content -LiteralPath $Output -Value $result -NoNewline
    Write-Verbose "wrote $Output"
} else { $result }
