{
  "id": "lua-dir-tree",
  "lang": "lua",
  "family": "dir-tree",
  "desc": "Lua: print a folder as a tree up to a depth (uses the find command, Unix)",
  "tags": [
    "tree",
    "directory",
    "folder",
    "structure",
    "list",
    "walk",
    "dirs"
  ],
  "vars": {
    "root": {
      "default": "."
    },
    "max_depth": {
      "default": 3,
      "type": "int"
    },
    "show_hidden": {
      "default": 0,
      "type": "int"
    }
  }
}
---
local root, maxd, hidden = {{root|q}}, {{max_depth}}, {{show_hidden}} == 1
-- POSIX find (works with GNU and BSD/macOS find): list directories, then everything.
local function lines(cmd)
  local p, out = assert(io.popen(cmd)), {}
  for l in p:lines() do out[#out + 1] = l end
  p:close()
  return out
end
local q = string.format("%q", root)
local dirs = {}
for _, d in ipairs(lines("find " .. q .. " -mindepth 1 -maxdepth " .. maxd .. " -type d 2>/dev/null")) do dirs[d] = true end
local all = lines("find " .. q .. " -mindepth 1 -maxdepth " .. maxd .. " 2>/dev/null | sort")
local prefix = root:gsub("/$", "") .. "/"
local count = 0
print(root)
for _, full in ipairs(all) do
  local rel = full:sub(1, #prefix) == prefix and full:sub(#prefix + 1) or full
  if hidden or not ("/" .. rel):find("/%.") then
    local depth = select(2, rel:gsub("/", ""))
    print(string.rep("    ", depth) .. "└── " .. rel:match("[^/]+$") .. (dirs[full] and "/" or ""))
    count = count + 1
  end
end
print(count .. " entries")
