{
  "id": "rb-find-files",
  "lang": "ruby",
  "family": "find-files",
  "desc": "Ruby: find files by glob pattern and minimum size, largest first",
  "tags": [
    "find",
    "files",
    "search",
    "glob",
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
    "pattern": {
      "default": "*"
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
hits = Dir.glob(File.join({{root|q}}, "**", {{pattern|q}})).select { |f| File.file?(f) }
          .map { |f| [File.size(f), f] }.select { |s, _| s >= {{min_kb}} * 1024 }.sort.reverse
puts "#{hits.size} files"
hits.first({{limit}}).each { |s, f| puts format("%10.1f KB  %s", s / 1024.0, f) }
