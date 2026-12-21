{
  "id": "c-universal",
  "lang": "c",
  "desc": "C universal skeleton: standard includes, read_text helper, run(argc, argv) returning an exit code",
  "tags": [
    "universal",
    "skeleton",
    "boilerplate",
    "main",
    "program",
    "starter",
    "generic",
    "c"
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
      "default": "printf(\"args: %d\\n\", argc - 1);",
      "desc": "the core logic; args = command-line arguments"
    }
  }
}
---
/* {{summary}} */
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
{{imports}}

/* Returns a malloc'd, NUL-terminated copy of the file, or NULL. */
static char *read_text(const char *path) {
    FILE *f = fopen(path, "rb");
    if (!f) return NULL;
    fseek(f, 0, SEEK_END);
    long n = ftell(f);
    rewind(f);
    char *buf = malloc((size_t)n + 1);
    if (buf) buf[fread(buf, 1, (size_t)n, f)] = 0;
    fclose(f);
    return buf;
}

{{helpers}}

static int run(int argc, char **argv) {
    (void)argv;
    // BODY: write only the core logic here. In scope: argc, argv, read_text(path) (malloc'd char*, NULL on error), stdio/stdlib/string; return non-zero to fail.
    // VARS: body (required), imports and helpers (optional). Everything else stays as is.
    // RETURNS: print results to stdout; errors are caught and exit with code 1.
    {{body|indent4}}
    return 0;
}

int main(int argc, char **argv) { return run(argc, argv); }
