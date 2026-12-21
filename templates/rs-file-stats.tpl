{
  "id": "rs-file-stats",
  "lang": "rust",
  "family": "file-stats",
  "desc": "Rust: line/word/byte counts (like wc) for files in a folder",
  "tags": [
    "wc",
    "count",
    "lines",
    "words",
    "bytes",
    "file",
    "stats",
    "size"
  ],
  "vars": {
    "folder": {
      "default": "."
    },
    "ext": {
      "default": "",
      "desc": "e.g. rs; empty = all"
    }
  }
}
---
use std::fs;

fn main() {
    let ext = {{ext|q}};
    let mut rows = Vec::new();
    for e in fs::read_dir({{folder|q}}).expect("cannot read folder").flatten() {
        let p = e.path();
        if !p.is_file() { continue; }
        if !ext.is_empty() && p.extension().map_or(true, |x| x.to_string_lossy() != ext.trim_start_matches('.')) { continue; }
        let bytes = fs::read(&p).unwrap_or_default();
        let text = String::from_utf8_lossy(&bytes);
        rows.push((p.display().to_string(), text.lines().count(), text.split_whitespace().count(), bytes.len()));
    }
    rows.sort();
    println!("{:>8} {:>8} {:>10}  file", "lines", "words", "bytes");
    let (mut tl, mut tw, mut tb) = (0, 0, 0);
    for (name, l, w, b) in &rows {
        println!("{:>8} {:>8} {:>10}  {}", l, w, b, name);
        tl += l; tw += w; tb += b;
    }
    println!("{:>8} {:>8} {:>10}  total ({} files)", tl, tw, tb, rows.len());
}
