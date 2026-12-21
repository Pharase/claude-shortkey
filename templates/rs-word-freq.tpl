{
  "id": "rs-word-freq",
  "lang": "rust",
  "family": "word-freq",
  "desc": "Rust: word frequency and text stats for a file",
  "tags": [
    "word",
    "frequency",
    "count",
    "text",
    "statistics",
    "words",
    "top"
  ],
  "vars": {
    "path": {
      "default": "input.txt"
    },
    "top": {
      "default": 20,
      "type": "int"
    },
    "min_len": {
      "default": 3,
      "type": "int"
    }
  }
}
---
use std::collections::{HashMap, HashSet};
use std::fs;

fn main() {
    let text = fs::read_to_string({{path|q}}).expect("cannot read file");
    let lower = text.to_lowercase();
    let words: Vec<&str> = lower.split(|c: char| !c.is_alphabetic()).filter(|w| !w.is_empty()).collect();
    let mut counts: HashMap<&str, usize> = HashMap::new();
    for w in &words {
        if w.chars().count() >= {{min_len}} { *counts.entry(*w).or_insert(0) += 1; }
    }
    let unique: HashSet<&&str> = words.iter().collect();
    println!("chars={} lines={} words={} unique={}", text.chars().count(), text.lines().count(), words.len(), unique.len());
    let mut v: Vec<_> = counts.into_iter().collect();
    v.sort_by(|a, b| b.1.cmp(&a.1).then(a.0.cmp(b.0)));
    for (w, n) in v.into_iter().take({{top}}) { println!("{:>6}  {}", n, w); }
}
