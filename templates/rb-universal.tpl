{
  "id": "rb-universal",
  "lang": "ruby",
  "desc": "Ruby universal skeleton: requires, read/write helpers, main(args) with error handling",
  "tags": [
    "universal",
    "skeleton",
    "boilerplate",
    "main",
    "program",
    "starter",
    "generic",
    "ruby"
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
      "default": "puts \"args: #{args.size}\"",
      "desc": "the core logic; args = command-line arguments"
    }
  }
}
---
# {{summary}}
require "json"
require "fileutils"
{{imports}}

def read_text(path) = File.read(path)
def write_text(path, text) = File.write(path, text)

{{helpers}}

def main(args)
  # BODY: write only the core logic here. In scope: args (Array of String), read_text(path), write_text(path, text), JSON, FileUtils.
  # VARS: body (required), imports and helpers (optional). Everything else stays as is.
  # RETURNS: print results to stdout; errors are caught and exit with code 1.
  {{body|indent2}}
end

begin
  main(ARGV)
rescue StandardError => e
  warn "error: #{e.message}"
  exit 1
end
