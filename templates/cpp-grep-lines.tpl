{
  "id": "cpp-grep-lines",
  "lang": "cpp",
  "family": "grep-lines",
  "desc": "C++: print lines of a file matching a regex (std::regex) with line numbers",
  "tags": [
    "grep",
    "search",
    "lines",
    "filter",
    "file",
    "log",
    "find",
    "text",
    "match",
    "regex"
  ],
  "vars": {
    "path": {
      "default": "input.txt"
    },
    "pattern": {
      "default": "error"
    },
    "ignore_case": {
      "default": 1,
      "type": "int"
    },
    "limit": {
      "default": 100,
      "type": "int"
    }
  }
}
---
#include <fstream>
#include <iostream>
#include <regex>
#include <string>
#include <vector>

int main() {
    auto flags = std::regex::ECMAScript | ({{ignore_case}} ? std::regex::icase : std::regex::flag_type{});
    std::regex re({{pattern|q}}, flags);
    std::ifstream in({{path|q}});
    if (!in) { std::cerr << "cannot open " << {{path|q}} << "\n"; return 1; }
    std::string line;
    std::vector<std::string> out;
    long no = 0, hits = 0;
    while (std::getline(in, line)) {
        ++no;
        if (std::regex_search(line, re) && hits++ < {{limit}}) out.push_back(std::to_string(no) + ": " + line);
    }
    std::cout << hits << " matching lines of " << no << "\n";
    for (auto &l : out) std::cout << "  " << l << "\n";
}
