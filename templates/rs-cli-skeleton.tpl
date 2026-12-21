{
  "id": "rs-cli-skeleton",
  "lang": "rust",
  "family": "cli-skeleton",
  "desc": "Rust (std only): command-line tool skeleton (-o/--output, -v, -h)",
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
use std::{env, fs, process};

fn usage() -> ! {
    println!("usage: {} [-o OUTPUT] [-v] INPUT\n{}", {{name|q}}, {{description|q}});
    process::exit(0)
}

fn main() {
    let (mut input, mut output, mut verbose) = (None, None, false);
    let mut args = env::args().skip(1);
    while let Some(a) = args.next() {
        match a.as_str() {
            "-h" | "--help" => usage(),
            "-v" | "--verbose" => verbose = true,
            "-o" | "--output" => output = args.next(),
            _ => input = Some(a),
        }
    }
    let Some(input) = input else { usage() };
    let data = fs::read_to_string(&input).unwrap_or_else(|e| { eprintln!("{}: {}", input, e); process::exit(1) });
    let result = data; // TODO: transform
    match output {
        Some(o) => { fs::write(&o, result).expect("write failed"); if verbose { eprintln!("wrote {}", o); } }
        None => print!("{}", result),
    }
}
