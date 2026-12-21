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
  -- BODY: write only the core logic here. In scope: args (table), read_text(path), write_text(path, text); error() to fail.
  -- VARS: body (required), imports and helpers (optional). Everything else stays as is.
  -- RETURNS: print results to stdout; errors are caught and exit with code 1.
  {{body|indent2}}
end

local ok, err = pcall(main, arg or {})
if not ok then
  io.stderr:write("error: " .. tostring(err) .. "\n")
  os.exit(1)
end
