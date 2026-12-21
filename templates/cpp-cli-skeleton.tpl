{
  "id": "cpp-cli-skeleton",
  "lang": "cpp",
  "family": "cli-skeleton",
  "desc": "C++: command-line tool skeleton (-o/--output, -v, -h)",
  "tags": [
    "cli",
    "command",
    "line",
    "args",
    "arguments",
    "skeleton",
    "boilerplate",
    "options"
  ],
  "run_args": [
    "--help"
  ],
  "vars": {
    "name": {
      "default": "mytool"
    },
    "description": {
      "default": "Process an input file."
    }
  }
}
---
#include <cstdlib>
#include <fstream>
#include <iostream>
#include <sstream>
#include <string>

[[noreturn]] void usage() {
    std::cout << "usage: " << {{name|q}} << " [-o OUTPUT] [-v] INPUT\n" << {{description|q}} << "\n";
    std::exit(0);
}

int main(int argc, char **argv) {
    std::string input, output;
    bool verbose = false;
    for (int i = 1; i < argc; ++i) {
        std::string a = argv[i];
        if (a == "-h" || a == "--help") usage();
        else if (a == "-v" || a == "--verbose") verbose = true;
        else if ((a == "-o" || a == "--output") && i + 1 < argc) output = argv[++i];
        else input = a;
    }
    if (input.empty()) usage();
    std::ifstream in(input);
    if (!in) { std::cerr << "cannot open " << input << "\n"; return 1; }
    std::stringstream buf;
    buf << in.rdbuf();
    std::string result = buf.str(); // TODO: transform
    if (!output.empty()) {
        std::ofstream(output) << result;
        if (verbose) std::cerr << "wrote " << output << "\n";
    } else std::cout << result;
}
