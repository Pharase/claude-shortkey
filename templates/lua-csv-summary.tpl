{
  "id": "lua-csv-summary",
  "lang": "lua",
  "family": "csv-summary",
  "desc": "Lua: summarize a CSV file (rows, columns, numeric min/max/mean)",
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
local delim = {{delimiter|q}}
local function split(s)
  local out, start = {}, 1
  while true do
    local i = s:find(delim, start, true)
    if not i then out[#out + 1] = s:sub(start); return out end
    out[#out + 1] = s:sub(start, i - 1)
    start = i + #delim
  end
end
local head, rows = nil, {}
for line in io.lines({{path|q}}) do
  line = line:gsub("\r$", "")
  if line ~= "" then
    if not head then head = split(line) else rows[#rows + 1] = split(line) end
  end
end
print("rows: " .. #rows)
print("columns (" .. #head .. "): " .. table.concat(head, ", "))
for i, col in ipairs(head) do
  local n, nums, sum, mn, mx, seen, uniq = 0, 0, 0, math.huge, -math.huge, {}, 0
  for _, r in ipairs(rows) do
    local v = r[i]
    if v and v ~= "" then
      n = n + 1
      if not seen[v] then seen[v] = true; uniq = uniq + 1 end
      local x = tonumber(v)
      if x then nums = nums + 1; sum = sum + x; mn = math.min(mn, x); mx = math.max(mx, x) end
    end
  end
  if n > 0 and nums == n then
    print(string.format("  %s: numeric min=%g max=%g mean=%.3f", col, mn, mx, sum / n))
  else
    print(string.format("  %s: text unique=%d", col, uniq))
  end
end
