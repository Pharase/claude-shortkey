{
  "id": "rs-find-files",
  "lang": "rust",
  "family": "find-files",
  "desc": "Rust: find files by extension and minimum size, largest first",
  "tags": [
    "find",
    "files",
    "search",
    "size",
    "large",
    "walk",
    "directory",
    "folder",
    "list"
  ],
  "vars": {
    "root": {
      "default": "."
    },
    "ext": {
      "default": "",
      "desc": "e.g. log; empty = all"
    },
    "min_kb": {
      "default": 0,
      "type": "int"
    },
    "limit": {
      "default": 20,
      "type": "int"
    }
  }
}
---
use std::fs;
use std::path::{Path, PathBuf};

fn walk(p: &Path, ext: &str, min: u64, out: &mut Vec<(u64, PathBuf)>) {
    let Ok(rd) = fs::read_dir(p) else { return };
    for e in rd.flatten() {
        let path = e.path();
        if path.is_dir() {
            let name = e.file_name().to_string_lossy().to_string();
            if name != ".git" && name != "target" && name != "node_modules" { walk(&path, ext, min, out); }
        } else if let Ok(m) = e.metadata() {
            let ext_ok = ext.is_empty() || path.extension().map_or(false, |x| x.to_string_lossy() == ext.trim_start_matches('.'));
            if ext_ok && m.len() >= min { out.push((m.len(), path)); }
        }
    }
}

fn main() {
    let mut hits = Vec::new();
    walk(Path::new({{root|q}}), {{ext|q}}, {{min_kb}} * 1024, &mut hits);
    hits.sort_by(|a, b| b.0.cmp(&a.0));
    println!("{} files", hits.len());
    for (s, p) in hits.iter().take({{limit}}) { println!("{:>10.1} KB  {}", *s as f64 / 1024.0, p.display()); }
}
