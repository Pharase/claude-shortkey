{
  "id": "cs-cli-skeleton",
  "lang": "csharp",
  "family": "cli-skeleton",
  "desc": "C#: command-line tool skeleton (-o/--output, -v, -h)",
  "tags": [
    "cli",
    "command",
    "line",
    "args",
    "arguments",
    "skeleton",
    "boilerplate",
    "options"
  ],
  "run_args": [
    "--help"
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
string? input = null, output = null;
bool verbose = false;
for (int i = 0; i < args.Length; i++)
{
    switch (args[i])
    {
        case "-h" or "--help": Usage(); return;
        case "-v" or "--verbose": verbose = true; break;
        case "-o" or "--output": output = args[++i]; break;
        default: input = args[i]; break;
    }
}
if (input is null) { Usage(); return; }
var result = File.ReadAllText(input); // TODO: transform
if (output is not null)
{
    File.WriteAllText(output, result);
    if (verbose) Console.Error.WriteLine($"wrote {output}");
}
else Console.Write(result);

static void Usage() => Console.WriteLine("usage: " + {{name|q}} + " [-o OUTPUT] [-v] INPUT\n" + {{description|q}});
