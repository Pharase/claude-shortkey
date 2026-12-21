{
  "id": "c-grep-lines",
  "lang": "c",
  "family": "grep-lines",
  "desc": "C (POSIX regex): print lines of a file matching an extended regex with line numbers",
  "tags": [
    "grep",
    "search",
    "lines",
    "filter",
    "file",
    "log",
    "find",
    "text",
    "match",
    "regex"
  ],
  "vars": {
    "path": {
      "default": "input.txt"
    },
    "pattern": {
      "default": "error"
    },
    "ignore_case": {
      "default": 1,
      "type": "int"
    },
    "limit": {
      "default": 100,
      "type": "int"
    }
  }
}
---
#define _GNU_SOURCE

#include <regex.h>
#include <stdio.h>
#include <stdlib.h>

int main(void) {
    regex_t re;
    if (regcomp(&re, {{pattern|q}}, REG_EXTENDED | REG_NOSUB | ({{ignore_case}} ? REG_ICASE : 0)) != 0) {
        fprintf(stderr, "invalid regex\n");
        return 2;
    }
    FILE *f = fopen({{path|q}}, "r");
    if (!f) { perror({{path|q}}); return 1; }
    char *line = NULL;
    size_t cap = 0;
    ssize_t n;
    long no = 0, hits = 0;
    while ((n = getline(&line, &cap, f)) != -1) {
        no++;
        if (n > 0 && line[n - 1] == '\n') line[n - 1] = 0;
        if (regexec(&re, line, 0, NULL, 0) == 0 && hits++ < {{limit}}) printf("%6ld: %s\n", no, line);
    }
    printf("%ld matching lines of %ld\n", hits, no);
    free(line);
    fclose(f);
    regfree(&re);
    return 0;
}
