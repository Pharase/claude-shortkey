{
  "id": "cs-grep-lines",
  "lang": "csharp",
  "family": "grep-lines",
  "desc": "C#: print lines of a file matching a regex with line numbers",
  "tags": [
    "grep",
    "search",
    "lines",
    "filter",
    "file",
    "log",
    "find",
    "text",
    "match",
    "regex"
  ],
  "vars": {
    "path": {
      "default": "input.txt"
    },
    "pattern": {
      "default": "error"
    },
    "ignore_case": {
      "default": 1,
      "type": "int"
    },
    "limit": {
      "default": 100,
      "type": "int"
    }
  }
}
---
using System.Text.RegularExpressions;

var re = new Regex({{pattern|q}}, {{ignore_case}} == 1 ? RegexOptions.IgnoreCase : RegexOptions.None);
var lines = File.ReadAllLines({{path|q}});
var hits = lines.Select((l, i) => (l, i)).Where(x => re.IsMatch(x.l)).ToList();
Console.WriteLine($"{hits.Count} matching lines of {lines.Length}");
foreach (var (l, i) in hits.Take({{limit}})) Console.WriteLine($"{i + 1,6}: {l}");
