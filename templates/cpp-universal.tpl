{
  "id": "cpp-universal",
  "lang": "cpp",
  "desc": "C++17 universal skeleton: standard includes, readText/writeText, run(args) with exception handling",
  "tags": [
    "universal",
    "skeleton",
    "boilerplate",
    "main",
    "program",
    "starter",
    "generic",
    "cpp"
  ],
  "family": "universal",
  "universal": true,
  "vars": {
    "summary": {
      "default": "Universal program",
      "desc": "one line, shown as a comment"
    },
    "imports": {
      "default": "",
      "desc": "extra imports/includes, one per line"
    },
    "helpers": {
      "default": "",
      "desc": "extra functions or types"
    },
    "body": {
      "default": "std::cout << \"args: \" << args.size() << \"\\n\";",
      "desc": "the core logic; args = command-line arguments"
    }
  }
}
---
// {{summary}}
#include <filesystem>
#include <fstream>
#include <iostream>
#include <sstream>
#include <string>
#include <vector>
{{imports}}

std::string readText(const std::string &p) {
    std::ifstream in(p);
    if (!in) throw std::runtime_error("cannot open " + p);
    std::stringstream ss;
    ss << in.rdbuf();
    return ss.str();
}
void writeText(const std::string &p, const std::string &text) { std::ofstream(p) << text; }

{{helpers}}

int run(const std::vector<std::string> &args) {
    // BODY: write only the core logic here. In scope: args (std::vector<std::string>), readText(p), writeText(p, s), std::filesystem; throw or return non-zero.
    // VARS: body (required), imports and helpers (optional). Everything else stays as is.
    // RETURNS: print results to stdout; errors are caught and exit with code 1.
    {{body|indent4}}
    return 0;
}

int main(int argc, char **argv) {
    try {
        return run(std::vector<std::string>(argv + 1, argv + argc));
    } catch (const std::exception &e) {
        std::cerr << "error: " << e.what() << "\n";
        return 1;
    }
}
