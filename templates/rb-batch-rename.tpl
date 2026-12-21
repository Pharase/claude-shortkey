{
  "id": "rb-batch-rename",
  "lang": "ruby",
  "family": "batch-rename",
  "desc": "Ruby: batch rename files in a folder by text find/replace (dry run by default)",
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
dir, find, repl, apply = {{folder|q}}, {{find|q}}, {{replace|q}}, {{apply}} == 1
n = 0
Dir.children(dir).sort.each do |name|
  src = File.join(dir, name)
  next unless File.file?(src) && name.include?(find)
  to = name.gsub(find, repl)
  if File.exist?(File.join(dir, to)) then puts "SKIP (exists) #{name} -> #{to}"; next end
  puts "#{apply ? "RENAMED" : "would rename"}: #{name} -> #{to}"
  File.rename(src, File.join(dir, to)) if apply
  n += 1
end
puts "#{n} file(s) #{apply ? "renamed" : "to rename (dry run; set apply=1)"}"
