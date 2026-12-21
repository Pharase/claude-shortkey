{
  "id": "lua-batch-rename",
  "lang": "lua",
  "family": "batch-rename",
  "desc": "Lua: batch rename files in a folder by text find/replace (dry run by default; uses ls, Unix)",
  "tags": [
    "rename",
    "batch",
    "files",
    "bulk",
    "replace",
    "move",
    "filenames"
  ],
  "vars": {
    "folder": {
      "default": "."
    },
    "find": {
      "default": " "
    },
    "replace": {
      "default": "_"
    },
    "apply": {
      "default": 0,
      "type": "int",
      "desc": "1 = rename"
    }
  }
}
---
local dir, find, repl, apply = {{folder|q}}, {{find|q}}, {{replace|q}}, {{apply}} == 1
local function plain_replace(s)
  local out, start = {}, 1
  while true do
    local i, j = s:find(find, start, true)
    if not i then out[#out + 1] = s:sub(start); break end
    out[#out + 1] = s:sub(start, i - 1) .. repl
    start = j + 1
  end
  return table.concat(out)
end
local p = assert(io.popen(string.format("find %q -maxdepth 1 -type f 2>/dev/null | sort", dir)))
local n = 0
for full in p:lines() do
  local name = full:match("[^/]+$")
  if find ~= "" and name:find(find, 1, true) then
    local to = plain_replace(name)
    local exists = io.open(dir .. "/" .. to, "r")
    if exists then exists:close(); print("SKIP (exists) " .. name .. " -> " .. to)
    else
      print((apply and "RENAMED" or "would rename") .. ": " .. name .. " -> " .. to)
      if apply then assert(os.rename(dir .. "/" .. name, dir .. "/" .. to)) end
      n = n + 1
    end
  end
end
p:close()
print(n .. " file(s) " .. (apply and "renamed" or "to rename (dry run; set apply=1)"))
