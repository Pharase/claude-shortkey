{
  "id": "rs-grep-lines",
  "lang": "rust",
  "family": "grep-lines",
  "desc": "Rust: print lines of a file containing a text (optionally case-insensitive) with line numbers",
  "tags": [
    "grep",
    "search",
    "lines",
    "filter",
    "file",
    "log",
    "find",
    "text",
    "match"
  ],
  "vars": {
    "path": {
      "default": "input.txt"
    },
    "pattern": {
      "default": "error"
    },
    "ignore_case": {
      "default": 1,
      "type": "int"
    },
    "limit": {
      "default": 100,
      "type": "int"
    }
  }
}
---
use std::fs;

fn main() {
    let text = fs::read_to_string({{path|q}}).expect("cannot read file");
    let ic = {{ignore_case}} == 1;
    let needle = if ic { {{pattern|q}}.to_lowercase() } else { {{pattern|q}}.to_string() };
    let mut out = Vec::new();
    let mut hits = 0;
    for (i, line) in text.lines().enumerate() {
        let hay = if ic { line.to_lowercase() } else { line.to_string() };
        if hay.contains(&needle) {
            hits += 1;
            if out.len() < {{limit}} { out.push(format!("{:>6}: {}", i + 1, line)); }
        }
    }
    println!("{} matching lines of {}", hits, text.lines().count());
    for l in out { println!("{}", l); }
}
