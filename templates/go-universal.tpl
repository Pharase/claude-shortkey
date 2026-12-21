{
  "id": "go-universal",
  "lang": "go",
  "desc": "Go universal skeleton: package main, readText/writeText, run(args) error with exit code; imports slot goes inside the import block",
  "tags": [
    "universal",
    "skeleton",
    "boilerplate",
    "main",
    "program",
    "starter",
    "generic",
    "go"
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
      "default": "fmt.Println(\"args:\", len(args))",
      "desc": "the core logic; args = command-line arguments"
    }
  }
}
---
// {{summary}}
package main

import (
	"fmt"
	"os"
	{{imports|indenttab}}
)

func readText(p string) (string, error) {
	b, err := os.ReadFile(p)
	return string(b), err
}

func writeText(p, text string) error { return os.WriteFile(p, []byte(text), 0o644) }

{{helpers}}

func run(args []string) error {
	{{body|indenttab}}
	return nil
}

func main() {
	if err := run(os.Args[1:]); err != nil {
		fmt.Fprintln(os.Stderr, "error:", err)
		os.Exit(1)
	}
}
