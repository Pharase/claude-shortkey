{
  "id": "lua-pattern-extract",
  "lang": "lua",
  "family": "regex-extract",
  "desc": "Lua: extract Lua-pattern matches (default: emails) from a file with counts",
  "tags": [
    "regex",
    "extract",
    "match",
    "pattern",
    "email",
    "url",
    "text",
    "parse",
    "log",
    "lua"
  ],
  "vars": {
    "path": {
      "default": "input.txt"
    },
    "pattern": {
      "default": "[%w%._%+%-]+@[%w%-]+%.[%w%.]+",
      "desc": "Lua pattern"
    },
    "limit": {
      "default": 50,
      "type": "int"
    }
  }
}
---
local f = assert(io.open({{path|q}}, "r"))
local text = f:read("a")
f:close()
local counts, total, list = {}, 0, {}
for m in text:gmatch({{pattern|q}}) do
  total = total + 1
  if not counts[m] then counts[m] = 0; list[#list + 1] = m end
  counts[m] = counts[m] + 1
end
table.sort(list, function(a, b) return counts[a] > counts[b] or (counts[a] == counts[b] and a < b) end)
print(total .. " matches, " .. #list .. " unique")
for i = 1, math.min({{limit}}, #list) do print(string.format("%5d  %s", counts[list[i]], list[i])) end
