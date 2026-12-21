{
  "id": "cs-batch-rename",
  "lang": "csharp",
  "family": "batch-rename",
  "desc": "C#: batch rename files in a folder by text find/replace (dry run by default)",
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
var (dir, find, repl, apply) = ({{folder|q}}, {{find|q}}, {{replace|q}}, {{apply}} == 1);
int n = 0;
foreach (var f in Directory.GetFiles(dir).OrderBy(x => x))
{
    var name = Path.GetFileName(f);
    if (!name.Contains(find)) continue;
    var to = Path.Combine(dir, name.Replace(find, repl));
    if (File.Exists(to)) { Console.WriteLine($"SKIP (exists) {name} -> {Path.GetFileName(to)}"); continue; }
    Console.WriteLine($"{(apply ? "RENAMED" : "would rename")}: {name} -> {Path.GetFileName(to)}");
    if (apply) File.Move(f, to);
    n++;
}
Console.WriteLine($"{n} file(s) {(apply ? "renamed" : "to rename (dry run; set apply=1)")}");
