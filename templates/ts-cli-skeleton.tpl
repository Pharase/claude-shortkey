{
  "id": "ts-cli-skeleton",
  "lang": "typescript",
  "family": "cli-skeleton",
  "desc": "TypeScript: command-line tool skeleton with node:util parseArgs (--output, --verbose, --help)",
  "tags": [
    "cli",
    "command",
    "line",
    "args",
    "arguments",
    "skeleton",
    "boilerplate",
    "parseargs"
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
import { parseArgs } from "node:util";
import { readFileSync, writeFileSync } from "node:fs";
const { values, positionals } = parseArgs({
  allowPositionals: true,
  options: { output: { type: "string", short: "o" }, verbose: { type: "boolean", short: "v" }, help: { type: "boolean", short: "h" } },
});
if (values.help || positionals.length === 0) {
  console.log(`usage: ${ {{name|q}} } <input> [-o output] [-v]\n${ {{description|q}} }`);
  process.exit(0);
}
const data = readFileSync(positionals[0], "utf8");
const result = data; // TODO: transform
if (values.output) { writeFileSync(values.output, result); if (values.verbose) console.error(`wrote ${values.output}`); }
else process.stdout.write(result);
