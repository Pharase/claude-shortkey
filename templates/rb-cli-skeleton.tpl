{
  "id": "rb-cli-skeleton",
  "lang": "ruby",
  "family": "cli-skeleton",
  "desc": "Ruby: command-line tool skeleton with OptionParser (--output, --verbose, --help)",
  "tags": [
    "cli",
    "command",
    "line",
    "optparse",
    "args",
    "arguments",
    "skeleton",
    "boilerplate"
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
require "optparse"
opts = {}
parser = OptionParser.new do |o|
  o.banner = "usage: #{ {{name|q}} } [options] INPUT\n#{ {{description|q}} }"
  o.on("-o", "--output FILE", "output file (default: stdout)") { |v| opts[:output] = v }
  o.on("-v", "--verbose") { opts[:verbose] = true }
  o.on("-h", "--help") { puts o; exit }
end
parser.parse!
abort(parser.to_s) if ARGV.empty?
result = File.read(ARGV[0]) # TODO: transform
if opts[:output]
  File.write(opts[:output], result)
  warn "wrote #{opts[:output]}" if opts[:verbose]
else
  print result
end
