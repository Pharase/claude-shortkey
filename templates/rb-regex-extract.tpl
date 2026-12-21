{
  "id": "rb-regex-extract",
  "lang": "ruby",
  "family": "regex-extract",
  "desc": "Ruby: extract regex matches (default: emails) from a file with counts",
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
found = File.read({{path|q}}).scan(Regexp.new({{pattern|q}})).map { |m| m.is_a?(Array) ? m.first : m }
counts = found.tally
puts "#{found.size} matches, #{counts.size} unique"
counts.sort_by { |m, n| [-n, m] }.first({{limit}}).each { |m, n| puts format("%5d  %s", n, m) }
