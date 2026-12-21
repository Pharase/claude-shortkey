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
local p = assert(io.popen(string.format("find %q -mindepth 1 -maxdepth %d -printf '%%y %%P\\n' 2>/dev/null | sort -k2", root, maxd)))
local count = 0
print(root)
for line in p:lines() do
  local kind, rel = line:match("^(%a) (.+)$")
  if rel and (hidden or not ("/" .. rel):find("/%.")) then
    local depth = select(2, rel:gsub("/", ""))
    print(string.rep("    ", depth) .. "└── " .. rel:match("[^/]+$") .. (kind == "d" and "/" or ""))
    count = count + 1
  end
end
p:close()
print(count .. " entries")
