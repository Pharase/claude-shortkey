{
  "id": "rs-universal",
  "lang": "rust",
  "desc": "Rust universal skeleton: std imports, read/write helpers, run(args) -> Result with exit code",
  "tags": [
    "universal",
    "skeleton",
    "boilerplate",
    "main",
    "program",
    "starter",
    "generic",
    "rust"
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
      "default": "println!(\"args: {}\", args.len());",
      "desc": "the core logic; args = command-line arguments"
    }
  }
}
---
// {{summary}}
#![allow(dead_code, unused_imports)]
use std::error::Error;
use std::{env, fs, process};
{{imports}}

fn read_text(p: &str) -> Result<String, Box<dyn Error>> { Ok(fs::read_to_string(p)?) }
fn write_text(p: &str, text: &str) -> Result<(), Box<dyn Error>> { Ok(fs::write(p, text)?) }

{{helpers}}

fn run(args: Vec<String>) -> Result<(), Box<dyn Error>> {
    // BODY: write only the core logic here. In scope: args (Vec<String>), read_text(p)?, write_text(p, s)?, fs, env; use ? or return Err to fail.
    // VARS: body (required), imports and helpers (optional). Everything else stays as is.
    // RETURNS: print results to stdout; errors are caught and exit with code 1.
    {{body|indent4}}
    Ok(())
}

fn main() {
    if let Err(e) = run(env::args().skip(1).collect()) {
        eprintln!("error: {}", e);
        process::exit(1);
    }
}
