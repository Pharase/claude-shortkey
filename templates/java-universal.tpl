{
  "id": "java-universal",
  "lang": "java",
  "desc": "Java universal skeleton: common imports, readText/writeText, run(args) with error handling",
  "tags": [
    "universal",
    "skeleton",
    "boilerplate",
    "main",
    "program",
    "starter",
    "generic",
    "java"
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
      "default": "System.out.println(\"args: \" + args.length);",
      "desc": "the core logic; args = command-line arguments"
    }
  }
}
---
// {{summary}}
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.*;
{{imports}}

class Main {
    static String readText(String p) throws IOException { return Files.readString(Path.of(p)); }
    static void writeText(String p, String text) throws IOException { Files.writeString(Path.of(p), text); }

    {{helpers|indent4}}

    static void run(String[] args) throws Exception {
        // BODY: write only the core logic here. In scope: args (String[]), readText(p), writeText(p, s), java.util.*, Files, Path; throw to fail.
        // VARS: body (required), imports and helpers (optional). Everything else stays as is.
        // RETURNS: print results to stdout; errors are caught and exit with code 1.
        {{body|indent8}}
    }

    public static void main(String[] args) {
        try {
            run(args);
        } catch (Exception e) {
            System.err.println("error: " + e.getMessage());
            System.exit(1);
        }
    }
}
