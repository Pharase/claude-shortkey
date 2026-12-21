{
  "id": "ps-csv-summary",
  "lang": "powershell",
  "family": "csv-summary",
  "desc": "PowerShell: summarize a CSV file (rows, columns, numeric min/max/mean)",
  "tags": [
    "csv",
    "summary",
    "stats",
    "describe",
    "table",
    "data",
    "columns",
    "analyze"
  ],
  "vars": {
    "path": {
      "default": "data.csv"
    },
    "delimiter": {
      "default": ","
    }
  }
}
---
$rows = @(Import-Csv -LiteralPath {{path|q}} -Delimiter {{delimiter|q}})
$cols = @($rows[0].PSObject.Properties.Name)
"rows: $($rows.Count)"
"columns ($($cols.Count)): $($cols -join ', ')"
foreach ($c in $cols) {
    $vals = @($rows | ForEach-Object { $_.$c } | Where-Object { $_ -ne '' })
    $nums = @($vals | Where-Object { $_ -as [double] -ne $null -and $_ -match '^\s*-?[\d.eE+-]+\s*$' })
    if ($vals.Count -gt 0 -and $nums.Count -eq $vals.Count) {
        $m = $nums | ForEach-Object { [double]$_ } | Measure-Object -Minimum -Maximum -Average
        '  {0}: numeric min={1} max={2} mean={3:N3}' -f $c, $m.Minimum, $m.Maximum, $m.Average
    } else {
        "  ${c}: text unique=$(@($vals | Sort-Object -Unique).Count)"
    }
}
