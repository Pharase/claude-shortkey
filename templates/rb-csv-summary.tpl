{
  "id": "rb-csv-summary",
  "lang": "ruby",
  "family": "csv-summary",
  "desc": "Ruby: summarize a CSV file (rows, columns, numeric stats, top values)",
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
require "csv"
rows = CSV.read({{path|q}}, headers: true, col_sep: {{delimiter|q}})
puts "rows: #{rows.size}"
puts "columns (#{rows.headers.size}): #{rows.headers.join(", ")}"
rows.headers.each do |c|
  vals = rows.map { |r| r[c] }.compact.reject(&:empty?)
  nums = vals.map { |v| Float(v, exception: false) }
  if !vals.empty? && nums.none?(&:nil?)
    puts format("  %s: numeric min=%g max=%g mean=%.4g", c, nums.min, nums.max, nums.sum / nums.size)
  else
    puts "  #{c}: text unique=#{vals.uniq.size} top=#{vals.tally.max_by(3) { |_, n| n }.to_h}"
  end
end
