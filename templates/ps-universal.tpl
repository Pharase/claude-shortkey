{
  "id": "ps-universal",
  "lang": "powershell",
  "desc": "PowerShell universal skeleton: stop on errors, Read-Text helper, Invoke-Main with error handling",
  "tags": [
    "universal",
    "skeleton",
    "boilerplate",
    "main",
    "program",
    "starter",
    "generic",
    "powershell"
  ],
  "family": "universal",
  "universal": true,
  "vars": {
    "summary": {
      "default": "Universal program",
      "desc": "one line, shown as a comment"
    },
    "imports": {
      "default": "",
      "desc": "extra imports/includes, one per line"
    },
    "helpers": {
      "default": "",
      "desc": "extra functions or types"
    },
    "body": {
      "default": "\"args: $($Arguments.Count)\"",
      "desc": "the core logic; args = command-line arguments"
    }
  }
}
---
# {{summary}}
$ErrorActionPreference = 'Stop'
{{imports}}

function Read-Text([string]$Path) { Get-Content -Raw -LiteralPath $Path }
function Write-Text([string]$Path, [string]$Text) { Set-Content -LiteralPath $Path -Value $Text -NoNewline }

{{helpers}}

function Invoke-Main([string[]]$Arguments) {
    # BODY: write only the core logic here. In scope: $Arguments (string[]), Read-Text $Path, Write-Text $Path $Text; throw to fail.
    # VARS: body (required), imports and helpers (optional). Everything else stays as is.
    # RETURNS: print results to stdout; errors are caught and exit with code 1.
    {{body|indent4}}
}

try {
    Invoke-Main $args
} catch {
    Write-Host "error: $($_.Exception.Message)"
    exit 1
}
