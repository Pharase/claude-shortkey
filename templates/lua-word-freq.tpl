{
  "id": "lua-word-freq",
  "lang": "lua",
  "family": "word-freq",
  "desc": "Lua: word frequency (ASCII letters) and text stats for a file",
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
local f = assert(io.open({{path|q}}, "r"))
local text = f:read("a")
f:close()
local counts, words, unique = {}, 0, 0
for w in text:lower():gmatch("%a+") do
  words = words + 1
  if not counts[w] then counts[w] = 0; unique = unique + 1 end
  counts[w] = counts[w] + 1
end
local _, lines = text:gsub("\n", "")
print(string.format("chars=%d lines=%d words=%d unique=%d", #text, lines, words, unique))
local list = {}
for w, n in pairs(counts) do if #w >= {{min_len}} then list[#list + 1] = { w, n } end end
table.sort(list, function(a, b) return a[2] > b[2] or (a[2] == b[2] and a[1] < b[1]) end)
for i = 1, math.min({{top}}, #list) do print(string.format("%6d  %s", list[i][2], list[i][1])) end
