{
  "id": "cpp-word-freq",
  "lang": "cpp",
  "family": "word-freq",
  "desc": "C++: word frequency (ASCII letters) and text stats for a file",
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
#include <algorithm>
#include <cctype>
#include <fstream>
#include <iostream>
#include <iterator>
#include <string>
#include <unordered_map>
#include <vector>

int main() {
    std::ifstream in({{path|q}});
    if (!in) { std::cerr << "cannot open file\n"; return 1; }
    std::string text((std::istreambuf_iterator<char>(in)), {});
    std::unordered_map<std::string, long> counts;
    long words = 0;
    std::string w;
    for (size_t i = 0; i <= text.size(); ++i) {
        unsigned char c = i < text.size() ? text[i] : ' ';
        if (std::isalpha(c)) { w += static_cast<char>(std::tolower(c)); continue; }
        if (w.empty()) continue;
        ++words;
        ++counts[w];
        w.clear();
    }
    std::cout << "chars=" << text.size() << " lines=" << std::count(text.begin(), text.end(), '\n')
              << " words=" << words << " unique=" << counts.size() << "\n";
    std::vector<std::pair<std::string, long>> v;
    for (auto &kv : counts) if (kv.first.size() >= {{min_len}}) v.push_back(kv);
    std::sort(v.begin(), v.end(), [](auto &a, auto &b) { return a.second != b.second ? a.second > b.second : a.first < b.first; });
    for (size_t i = 0; i < v.size() && i < {{top}}; ++i) std::cout << v[i].second << "  " << v[i].first << "\n";
}
