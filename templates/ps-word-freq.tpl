{
  "id": "ps-word-freq",
  "lang": "powershell",
  "family": "word-freq",
  "desc": "PowerShell: word frequency and text stats for a file",
  "tags": [
    "word",
    "frequency",
    "count",
    "text",
    "statistics",
    "words",
    "top"
  ],
  "vars": {
    "path": {
      "default": "input.txt"
    },
    "top": {
      "default": 20,
      "type": "int"
    },
    "min_len": {
      "default": 3,
      "type": "int"
    }
  }
}
---
$text = Get-Content -Raw -LiteralPath {{path|q}}
$words = @([regex]::Matches($text.ToLowerInvariant(), '\p{L}+') | ForEach-Object Value)
"chars=$($text.Length) lines=$(@($text -split "`n").Count) words=$($words.Count) unique=$(@($words | Sort-Object -Unique).Count)"
$words | Where-Object { $_.Length -ge {{min_len}} } | Group-Object -NoElement |
    Sort-Object @{ Expression = 'Count'; Descending = $true }, Name | Select-Object -First {{top}} |
    ForEach-Object { '{0,6}  {1}' -f $_.Count, $_.Name }
