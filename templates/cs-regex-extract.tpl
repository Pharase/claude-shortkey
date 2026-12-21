{
  "id": "cs-regex-extract",
  "lang": "csharp",
  "family": "regex-extract",
  "desc": "C#: extract regex matches (default: emails) from a file with counts",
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
using System.Text.RegularExpressions;

var found = Regex.Matches(File.ReadAllText({{path|q}}), {{pattern|q}}).Select(m => m.Value).ToList();
var groups = found.GroupBy(x => x).OrderByDescending(g => g.Count()).ThenBy(g => g.Key).ToList();
Console.WriteLine($"{found.Count} matches, {groups.Count} unique");
foreach (var g in groups.Take({{limit}})) Console.WriteLine($"{g.Count(),5}  {g.Key}");
