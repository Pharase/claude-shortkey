{
  "id": "cpp-batch-rename",
  "lang": "cpp",
  "family": "batch-rename",
  "desc": "C++17: batch rename files in a folder by text find/replace (dry run by default)",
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
#include <algorithm>
#include <filesystem>
#include <iostream>
#include <vector>
namespace fs = std::filesystem;

int main() {
    const std::string find = {{find|q}}, repl = {{replace|q}};
    const bool apply = {{apply}} == 1;
    std::vector<fs::path> files;
    for (auto &e : fs::directory_iterator({{folder|q}})) if (e.is_regular_file()) files.push_back(e.path());
    std::sort(files.begin(), files.end());
    int n = 0;
    for (auto &p : files) {
        std::string name = p.filename().string();
        if (find.empty() || name.find(find) == std::string::npos) continue;
        std::string to = name;
        for (size_t pos = 0; (pos = to.find(find, pos)) != std::string::npos; pos += repl.size()) to.replace(pos, find.size(), repl);
        auto dest = p.parent_path() / to;
        if (fs::exists(dest)) { std::cout << "SKIP (exists) " << name << " -> " << to << "\n"; continue; }
        std::cout << (apply ? "RENAMED" : "would rename") << ": " << name << " -> " << to << "\n";
        if (apply) fs::rename(p, dest);
        ++n;
    }
    std::cout << n << " file(s) " << (apply ? "renamed" : "to rename (dry run; set apply=1)") << "\n";
}
