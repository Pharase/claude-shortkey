{
  "id": "cpp-dir-tree",
  "lang": "cpp",
  "family": "dir-tree",
  "desc": "C++17: print a folder as a tree up to a depth (std::filesystem)",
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
#include <algorithm>
#include <filesystem>
#include <iostream>
#include <vector>
namespace fs = std::filesystem;

static int count = 0;

void walk(const fs::path &dir, const std::string &prefix, int depth) {
    if (depth >= {{max_depth}}) return;
    std::vector<fs::directory_entry> kids;
    std::error_code ec;
    for (auto &e : fs::directory_iterator(dir, ec))
        if ({{show_hidden}} || e.path().filename().string()[0] != '.') kids.push_back(e);
    std::sort(kids.begin(), kids.end(), [](auto &a, auto &b) { return a.path().filename() < b.path().filename(); });
    for (size_t i = 0; i < kids.size(); ++i) {
        bool last = i + 1 == kids.size(), is_dir = kids[i].is_directory(ec);
        std::cout << prefix << (last ? "└── " : "├── ") << kids[i].path().filename().string() << (is_dir ? "/" : "") << "\n";
        ++count;
        if (is_dir) walk(kids[i].path(), prefix + (last ? "    " : "│   "), depth + 1);
    }
}

int main() {
    std::cout << {{root|q}} << "\n";
    walk({{root|q}}, "", 0);
    std::cout << count << " entries\n";
}
