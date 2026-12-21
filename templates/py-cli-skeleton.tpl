{
  "id": "py-cli-skeleton",
  "lang": "python",
  "family": "cli-skeleton",
  "desc": "Python command-line tool skeleton with argparse, input file, --output, --verbose",
  "tags": ["cli", "argparse", "command", "line", "tool", "skeleton", "boilerplate", "arguments"],
  "run_args": ["--help"],
  "vars": {
    "name": {"default": "mytool"},
    "description": {"default": "Process an input file."}
  }
}
---
#!/usr/bin/env python3
import argparse
import logging
import sys


def run(args):
    with open(args.input, encoding="utf-8") as f:
        data = f.read()
    result = data  # TODO: transform data
    if args.output:
        with open(args.output, "w", encoding="utf-8") as f:
            f.write(result)
        logging.info("wrote %s", args.output)
    else:
        sys.stdout.write(result)


def main(argv=None):
    p = argparse.ArgumentParser(prog={{name|q}}, description={{description|q}})
    p.add_argument("input", help="input file")
    p.add_argument("-o", "--output", help="output file (default: stdout)")
    p.add_argument("-v", "--verbose", action="store_true")
    args = p.parse_args(argv)
    logging.basicConfig(level=logging.INFO if args.verbose else logging.WARNING, format="%(message)s")
    run(args)


if __name__ == "__main__":
    main()
