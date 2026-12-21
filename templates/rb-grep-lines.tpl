{
  "id": "rb-grep-lines",
  "lang": "ruby",
  "family": "grep-lines",
  "desc": "Ruby: print lines of a file matching a regex with line numbers",
  "tags": [
    "grep",
    "search",
    "lines",
    "filter",
    "regex",
    "file",
    "log",
    "find",
    "text"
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
re = Regexp.new({{pattern|q}}, {{ignore_case}} == 1 ? Regexp::IGNORECASE : nil)
lines = File.readlines({{path|q}}, chomp: true)
hits = lines.each_with_index.select { |l, _| re.match?(l) }
puts "#{hits.size} matching lines of #{lines.size}"
hits.first({{limit}}).each { |l, i| puts format("%6d: %s", i + 1, l) }
