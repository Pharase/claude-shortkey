{
  "id": "cpp-find-files",
  "lang": "cpp",
  "family": "find-files",
  "desc": "C++17: find files by extension and minimum size, largest first",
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
#include <algorithm>
#include <cstdio>
#include <filesystem>
#include <string>
#include <vector>
namespace fs = std::filesystem;

int main() {
    std::string ext = {{ext|q}};
    if (!ext.empty() && ext[0] != '.') ext = "." + ext;
    std::vector<std::pair<std::uintmax_t, std::string>> hits;
    std::error_code ec;
    for (auto it = fs::recursive_directory_iterator({{root|q}}, fs::directory_options::skip_permission_denied, ec);
         it != fs::recursive_directory_iterator(); it.increment(ec)) {
        if (!it->is_regular_file(ec)) continue;
        if (!ext.empty() && it->path().extension() != ext) continue;
        auto size = it->file_size(ec);
        if (size >= {{min_kb}} * 1024ULL) hits.emplace_back(size, it->path().string());
    }
    std::sort(hits.rbegin(), hits.rend());
    std::printf("%zu files\n", hits.size());
    for (size_t i = 0; i < hits.size() && i < {{limit}}; ++i) std::printf("%10.1f KB  %s\n", hits[i].first / 1024.0, hits[i].second.c_str());
}
