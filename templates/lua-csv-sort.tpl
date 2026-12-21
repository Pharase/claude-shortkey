{
  "id": "lua-csv-sort",
  "lang": "lua",
  "family": "csv-sort",
  "desc": "Lua: sort CSV rows by a column (numeric or text) and print the top N",
  "tags": [
    "csv",
    "sort",
    "top",
    "rank",
    "order",
    "table",
    "report"
  ],
  "vars": {
    "path": {
      "default": "data.csv"
    },
    "column": {
      "default": "score"
    },
    "desc": {
      "default": 1,
      "type": "int",
      "desc": "1 = descending"
    },
    "top": {
      "default": 10,
      "type": "int"
    }
  }
}
---
local rows, head = {}, nil
for line in io.lines({{path|q}}) do
  line = line:gsub("\r$", "")
  if line ~= "" then
    local cells = {}
    for c in (line .. ","):gmatch("([^,]*),") do cells[#cells + 1] = c end
    if not head then head = cells else rows[#rows + 1] = cells end
  end
end
local col
for i, h in ipairs(head) do if h == {{column|q}} then col = i end end
assert(col, "column not found: " .. {{column|q}})
local desc = {{desc}} == 1
table.sort(rows, function(a, b)
  local x, y = tonumber(a[col]) or a[col], tonumber(b[col]) or b[col]
  if type(x) ~= type(y) then x, y = tostring(x), tostring(y) end
  if desc then return x > y else return x < y end
end)
print(table.concat(head, " | "))
for i = 1, math.min({{top}}, #rows) do print(table.concat(rows[i], " | ")) end
