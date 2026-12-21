{
  "id": "js-universal",
  "lang": "javascript",
  "desc": "JavaScript (Node ESM) universal skeleton: fs/path imports, readText/writeText, async main(args) with error handling",
  "tags": [
    "universal",
    "skeleton",
    "boilerplate",
    "main",
    "program",
    "starter",
    "generic",
    "javascript"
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
      "default": "console.log(\"args:\", args.length);",
      "desc": "the core logic; args = command-line arguments"
    }
  }
}
---
// {{summary}}
import fs from "node:fs";
import path from "node:path";
{{imports}}

const readText = (p) => fs.readFileSync(p, "utf8");
const writeText = (p, text) => fs.writeFileSync(p, text);

{{helpers}}

async function main(args) {
  // BODY: write only the core logic here. In scope: args (string[]), readText(p), writeText(p, text), fs, path; await is allowed.
  // VARS: body (required), imports and helpers (optional). Everything else stays as is.
  // RETURNS: print results to stdout; errors are caught and exit with code 1.
  {{body|indent2}}
}

main(process.argv.slice(2)).catch((e) => {
  console.error("error:", e.message);
  process.exit(1);
});
