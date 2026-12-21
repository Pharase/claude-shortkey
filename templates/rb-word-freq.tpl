{
  "id": "rb-word-freq",
  "lang": "ruby",
  "family": "word-freq",
  "desc": "Ruby: word frequency and text stats for a file",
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
text = File.read({{path|q}})
words = text.downcase.scan(/\p{L}+/)
puts "chars=#{text.size} lines=#{text.lines.size} words=#{words.size} unique=#{words.uniq.size}"
words.select { |w| w.size >= {{min_len}} }.tally.sort_by { |w, n| [-n, w] }.first({{top}}).each { |w, n| puts format("%6d  %s", n, w) }
