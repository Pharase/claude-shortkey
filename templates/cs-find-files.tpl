{
  "id": "cs-find-files",
  "lang": "csharp",
  "family": "find-files",
  "desc": "C#: find files by extension and minimum size, largest first",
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
var ext = {{ext|q}}.TrimStart('.');
var hits = new DirectoryInfo({{root|q}})
    .EnumerateFiles(ext == "" ? "*" : "*." + ext, new EnumerationOptions { RecurseSubdirectories = true, IgnoreInaccessible = true })
    .Where(f => f.Length >= {{min_kb}} * 1024L)
    .OrderByDescending(f => f.Length).ToList();
Console.WriteLine($"{hits.Count} files");
foreach (var f in hits.Take({{limit}})) Console.WriteLine($"{f.Length / 1024.0,10:F1} KB  {Path.GetRelativePath({{root|q}}, f.FullName)}");
