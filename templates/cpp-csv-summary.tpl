{
  "id": "cpp-csv-summary",
  "lang": "cpp",
  "family": "csv-summary",
  "desc": "C++: summarize a CSV file (rows, columns, numeric min/max/mean)",
  "tags": [
    "csv",
    "summary",
    "stats",
    "describe",
    "table",
    "data",
    "columns",
    "analyze"
  ],
  "vars": {
    "path": {
      "default": "data.csv"
    },
    "delimiter": {
      "default": ","
    }
  }
}
---
#include <algorithm>
#include <fstream>
#include <iostream>
#include <set>
#include <sstream>
#include <string>
#include <vector>

std::vector<std::string> split(const std::string &s, char d) {
    std::vector<std::string> out;
    std::stringstream ss(s);
    std::string cell;
    while (std::getline(ss, cell, d)) out.push_back(cell);
    if (!s.empty() && s.back() == d) out.emplace_back();
    return out;
}

int main() {
    std::ifstream in({{path|q}});
    if (!in) { std::cerr << "cannot open file\n"; return 1; }
    char d = std::string({{delimiter|q}})[0];
    std::string line;
    std::vector<std::string> head;
    std::vector<std::vector<std::string>> rows;
    while (std::getline(in, line)) {
        if (!line.empty() && line.back() == '\r') line.pop_back();
        if (line.empty()) continue;
        if (head.empty()) head = split(line, d); else rows.push_back(split(line, d));
    }
    std::cout << "rows: " << rows.size() << "\ncolumns (" << head.size() << "):";
    for (size_t i = 0; i < head.size(); ++i) std::cout << (i ? ", " : " ") << head[i];
    std::cout << "\n";
    for (size_t i = 0; i < head.size(); ++i) {
        std::vector<double> nums;
        std::set<std::string> uniq;
        size_t vals = 0;
        for (auto &r : rows) {
            if (i >= r.size() || r[i].empty()) continue;
            ++vals;
            uniq.insert(r[i]);
            try { size_t pos; double v = std::stod(r[i], &pos); if (pos == r[i].size()) nums.push_back(v); } catch (...) {}
        }
        if (vals && nums.size() == vals) {
            double sum = 0;
            for (double v : nums) sum += v;
            std::cout << "  " << head[i] << ": numeric min=" << *std::min_element(nums.begin(), nums.end())
                      << " max=" << *std::max_element(nums.begin(), nums.end()) << " mean=" << sum / nums.size() << "\n";
        } else std::cout << "  " << head[i] << ": text unique=" << uniq.size() << "\n";
    }
}
