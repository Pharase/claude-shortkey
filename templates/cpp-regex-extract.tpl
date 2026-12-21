{
  "id": "cpp-regex-extract",
  "lang": "cpp",
  "family": "regex-extract",
  "desc": "C++: extract regex matches (default: emails) from a file with counts",
  "tags": [
    "regex",
    "extract",
    "match",
    "pattern",
    "email",
    "url",
    "text",
    "parse",
    "log"
  ],
  "vars": {
    "path": {
      "default": "input.txt"
    },
    "pattern": {
      "default": "[\\w.+-]+@[\\w-]+\\.[\\w.]+"
    },
    "limit": {
      "default": 50,
      "type": "int"
    }
  }
}
---
#include <algorithm>
#include <fstream>
#include <iostream>
#include <iterator>
#include <map>
#include <regex>
#include <string>
#include <vector>

int main() {
    std::ifstream in({{path|q}});
    if (!in) { std::cerr << "cannot open file\n"; return 1; }
    std::string text((std::istreambuf_iterator<char>(in)), {});
    std::regex re({{pattern|q}});
    std::map<std::string, int> counts;
    int total = 0;
    for (std::sregex_iterator it(text.begin(), text.end(), re), end; it != end; ++it) { ++counts[it->str()]; ++total; }
    std::vector<std::pair<std::string, int>> v(counts.begin(), counts.end());
    std::stable_sort(v.begin(), v.end(), [](auto &a, auto &b) { return a.second > b.second; });
    std::cout << total << " matches, " << v.size() << " unique\n";
    for (size_t i = 0; i < v.size() && i < {{limit}}; ++i) std::cout << v[i].second << "  " << v[i].first << "\n";
}
