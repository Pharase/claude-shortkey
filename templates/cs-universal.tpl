{
  "id": "cs-universal",
  "lang": "csharp",
  "desc": "C# (.NET 10 file-based) universal skeleton: usings, ReadText/WriteText, Run(args) with error handling",
  "tags": [
    "universal",
    "skeleton",
    "boilerplate",
    "main",
    "program",
    "starter",
    "generic",
    "csharp"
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
      "default": "Console.WriteLine($\"args: {args.Length}\");",
      "desc": "the core logic; args = command-line arguments"
    }
  }
}
---
#:property PublishAot=false
// {{summary}}
using System.Text;
{{imports}}

try
{
    Run(args);
}
catch (Exception e)
{
    Console.Error.WriteLine($"error: {e.Message}");
    Environment.Exit(1);
}

static string ReadText(string p) => File.ReadAllText(p);
static void WriteText(string p, string text) => File.WriteAllText(p, text);

{{helpers}}

static void Run(string[] args)
{
    // BODY: write only the core logic here. In scope: args (string[]), ReadText(p), WriteText(p, s), File, Path, LINQ; throw to fail.
    // VARS: body (required), imports and helpers (optional). Everything else stays as is.
    // RETURNS: print results to stdout; errors are caught and exit with code 1.
    {{body|indent4}}
}
