{
  "id": "lua-ini-parse",
  "lang": "lua",
  "family": "ini-parse",
  "desc": "Lua: parse an INI config file into sections and keys, print or look up a key",
  "tags": [
    "ini",
    "config",
    "configuration",
    "parse",
    "settings",
    "key",
    "value",
    "section"
  ],
  "vars": {
    "path": {
      "default": "config.ini"
    },
    "key": {
      "default": "",
      "desc": "section.key to look up; empty = print all"
    }
  }
}
---
local data, section = {}, "default"
for line in io.lines({{path|q}}) do
  line = line:gsub("^%s+", ""):gsub("%s+$", "")
  if line ~= "" and not line:match("^[;#]") then
    local s = line:match("^%[(.-)%]$")
    if s then section = s
    else
      local k, v = line:match("^([^=]-)%s*=%s*(.*)$")
      if k then
        data[section] = data[section] or {}
        data[section][k] = v:gsub('^"(.*)"$', "%1")
      end
    end
  end
end
local want = {{key|q}}
if want ~= "" then
  local s, k = want:match("^(.-)%.([^.]+)$")
  local v = data[s or "default"] and data[s or "default"][k or want]
  print(want .. " = " .. tostring(v))
else
  local names = {}
  for s in pairs(data) do names[#names + 1] = s end
  table.sort(names)
  for _, s in ipairs(names) do
    print("[" .. s .. "]")
    local keys = {}
    for k in pairs(data[s]) do keys[#keys + 1] = k end
    table.sort(keys)
    for _, k in ipairs(keys) do print("  " .. k .. " = " .. data[s][k]) end
  end
end
