{
  "id": "lua-cli-skeleton",
  "lang": "lua",
  "family": "cli-skeleton",
  "desc": "Lua: command-line script skeleton using arg (-o, -v, -h)",
  "tags": [
    "cli",
    "command",
    "line",
    "args",
    "arguments",
    "skeleton",
    "boilerplate",
    "options"
  ],
  "run_args": [
    "--help"
  ],
  "vars": {
    "name": {
      "default": "mytool"
    },
    "description": {
      "default": "Process an input file."
    }
  }
}
---
local function usage()
  print("usage: " .. {{name|q}} .. " [-o OUTPUT] [-v] INPUT\n" .. {{description|q}})
  os.exit(0)
end
local input, output, verbose
local i = 1
while i <= #arg do
  local a = arg[i]
  if a == "-h" or a == "--help" then usage()
  elseif a == "-v" or a == "--verbose" then verbose = true
  elseif a == "-o" or a == "--output" then i = i + 1; output = arg[i]
  else input = a end
  i = i + 1
end
if not input then usage() end
local f = assert(io.open(input, "rb"))
local result = f:read("a") -- TODO: transform
f:close()
if output then
  local o = assert(io.open(output, "wb")); o:write(result); o:close()
  if verbose then io.stderr:write("wrote " .. output .. "\n") end
else io.write(result) end
