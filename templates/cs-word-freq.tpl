{
  "id": "cs-word-freq",
  "lang": "csharp",
  "family": "word-freq",
  "desc": "C#: word frequency and text stats for a file",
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
using System.Text.RegularExpressions;

var text = File.ReadAllText({{path|q}});
var words = Regex.Matches(text.ToLowerInvariant(), @"\p{L}+").Select(m => m.Value).ToList();
Console.WriteLine($"chars={text.Length} lines={text.Split('\n').Length} words={words.Count} unique={words.Distinct().Count()}");
foreach (var g in words.Where(w => w.Length >= {{min_len}}).GroupBy(w => w)
             .OrderByDescending(g => g.Count()).ThenBy(g => g.Key).Take({{top}}))
    Console.WriteLine($"{g.Count(),6}  {g.Key}");
