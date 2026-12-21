{
  "id": "rs-batch-rename",
  "lang": "rust",
  "family": "batch-rename",
  "desc": "Rust: batch rename files in a folder by text find/replace (dry run by default)",
  "tags": [
    "rename",
    "batch",
    "files",
    "bulk",
    "replace",
    "move",
    "filenames"
  ],
  "vars": {
    "folder": {
      "default": "."
    },
    "find": {
      "default": " "
    },
    "replace": {
      "default": "_"
    },
    "apply": {
      "default": 0,
      "type": "int",
      "desc": "1 = rename"
    }
  }
}
---
use std::fs;
use std::path::Path;

fn main() {
    let (dir, find, repl, apply) = ({{folder|q}}, {{find|q}}, {{replace|q}}, {{apply}} == 1);
    let mut names: Vec<String> = fs::read_dir(dir).expect("cannot read folder").flatten()
        .filter(|e| e.path().is_file())
        .map(|e| e.file_name().to_string_lossy().to_string())
        .collect();
    names.sort();
    let mut n = 0;
    for name in names.iter().filter(|f| f.contains(find)) {
        let to = name.replace(find, repl);
        if Path::new(dir).join(&to).exists() { println!("SKIP (exists) {} -> {}", name, to); continue; }
        println!("{}: {} -> {}", if apply { "RENAMED" } else { "would rename" }, name, to);
        if apply { fs::rename(Path::new(dir).join(name), Path::new(dir).join(&to)).expect("rename failed"); }
        n += 1;
    }
    println!("{} file(s) {}", n, if apply { "renamed" } else { "to rename (dry run; set apply=1)" });
}
