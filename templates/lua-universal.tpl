{
  "id": "lua-universal",
  "lang": "lua",
  "desc": "Lua universal skeleton: read/write helpers, main(args) run under pcall with exit status",
  "tags": [
    "universal",
    "skeleton",
    "boilerplate",
    "main",
    "program",
    "starter",
    "generic",
    "lua"
  ],
  "family": "universal",
  "universal": true,
  "vars": {
    "summary": {
      "default": "Universal program",
      "desc": "one line, shown as a comment"
    },
    "imports": {
      "default": "",
      "desc": "extra imports/includes, one per line"
    },
    "helpers": {
      "default": "",
      "desc": "extra functions or types"
    },
    "body": {
      "default": "print(\"args: \" .. #args)",
      "desc": "the core logic; args = command-line arguments"
    }
  }
}
---
-- {{summary}}
{{imports}}

local function read_text(path)
  local f = assert(io.open(path, "rb"))
  local s = f:read("a")
  f:close()
  return s
end

local function write_text(path, text)
  local f = assert(io.open(path, "wb"))
  f:write(text)
  f:close()
end

{{helpers}}

local function main(args)
  {{body|indent2}}
end

local ok, err = pcall(main, arg or {})
if not ok then
  io.stderr:write("error: " .. tostring(err) .. "\n")
  os.exit(1)
end
