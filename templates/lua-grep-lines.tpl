{
  "id": "lua-grep-lines",
  "lang": "lua",
  "family": "grep-lines",
  "desc": "Lua: print lines of a file containing a text or Lua pattern, with line numbers",
  "tags": [
    "grep",
    "search",
    "lines",
    "filter",
    "file",
    "log",
    "find",
    "text",
    "match"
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
    "plain": {
      "default": 1,
      "type": "int",
      "desc": "1 = plain text, 0 = Lua pattern"
    },
    "limit": {
      "default": 100,
      "type": "int"
    }
  }
}
---
local pat, ic, plain = {{pattern|q}}, {{ignore_case}} == 1, {{plain}} == 1
if ic then pat = pat:lower() end
local hits, total, out = 0, 0, {}
for line in io.lines({{path|q}}) do
  total = total + 1
  local hay = ic and line:lower() or line
  if hay:find(pat, 1, plain) then
    hits = hits + 1
    if #out < {{limit}} then out[#out + 1] = string.format("%6d: %s", total, line) end
  end
end
print(hits .. " matching lines of " .. total)
for _, l in ipairs(out) do print(l) end
