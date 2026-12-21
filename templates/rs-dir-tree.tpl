{
  "id": "rs-dir-tree",
  "lang": "rust",
  "family": "dir-tree",
  "desc": "Rust: print a folder as a tree up to a depth",
  "tags": [
    "tree",
    "directory",
    "folder",
    "structure",
    "list",
    "walk",
    "dirs"
  ],
  "vars": {
    "root": {
      "default": "."
    },
    "max_depth": {
      "default": 3,
      "type": "int"
    },
    "show_hidden": {
      "default": 0,
      "type": "int"
    }
  }
}
---
use std::fs;
use std::path::Path;

fn walk(p: &Path, prefix: &str, depth: usize, count: &mut usize) {
    if depth >= {{max_depth}} { return; }
    let Ok(rd) = fs::read_dir(p) else { return };
    let mut entries: Vec<_> = rd.flatten()
        .filter(|e| {{show_hidden}} == 1 || !e.file_name().to_string_lossy().starts_with('.'))
        .collect();
    entries.sort_by_key(|e| e.file_name());
    let n = entries.len();
    for (i, e) in entries.iter().enumerate() {
        let last = i + 1 == n;
        let is_dir = e.path().is_dir();
        println!("{}{}{}{}", prefix, if last { "└── " } else { "├── " }, e.file_name().to_string_lossy(), if is_dir { "/" } else { "" });
        *count += 1;
        if is_dir { walk(&e.path(), &format!("{}{}", prefix, if last { "    " } else { "│   " }), depth + 1, count); }
    }
}

fn main() {
    let root = {{root|q}};
    println!("{}", root);
    let mut count = 0;
    walk(Path::new(root), "", 0, &mut count);
    println!("{} entries", count);
}
