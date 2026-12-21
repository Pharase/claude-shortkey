{
  "id": "cs-csv-summary",
  "lang": "csharp",
  "family": "csv-summary",
  "desc": "C#: summarize a CSV file (rows, columns, numeric min/max/mean)",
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
using System.Globalization;

var lines = File.ReadAllLines({{path|q}}).Where(l => l.Trim().Length > 0).ToArray();
var delim = {{delimiter|q}};
var head = lines[0].Split(delim);
var rows = lines.Skip(1).Select(l => l.Split(delim)).ToList();
Console.WriteLine($"rows: {rows.Count}");
Console.WriteLine($"columns ({head.Length}): {string.Join(", ", head)}");
for (int i = 0; i < head.Length; i++)
{
    var vals = rows.Where(r => r.Length > i && r[i] != "").Select(r => r[i]).ToList();
    var nums = vals.Select(v => double.TryParse(v, NumberStyles.Float, CultureInfo.InvariantCulture, out var d) ? d : (double?)null).ToList();
    if (vals.Count > 0 && nums.All(n => n.HasValue))
        Console.WriteLine($"  {head[i]}: numeric min={nums.Min()} max={nums.Max()} mean={nums.Average():F3}");
    else
        Console.WriteLine($"  {head[i]}: text unique={vals.Distinct().Count()}");
}
