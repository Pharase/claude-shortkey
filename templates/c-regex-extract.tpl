{
  "id": "c-regex-extract",
  "lang": "c",
  "family": "regex-extract",
  "desc": "C (POSIX regex): extract matches (default: emails) from a file with counts",
  "tags": [
    "regex",
    "extract",
    "match",
    "pattern",
    "email",
    "url",
    "text",
    "parse",
    "log"
  ],
  "vars": {
    "path": {
      "default": "input.txt"
    },
    "pattern": {
      "default": "[[:alnum:]._+-]+@[[:alnum:]-]+\\.[[:alnum:].]+",
      "desc": "POSIX extended regex"
    },
    "limit": {
      "default": 50,
      "type": "int"
    }
  }
}
---
#define _GNU_SOURCE

#include <regex.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct { char *s; int n; } Item;

static int cmp(const void *a, const void *b) {
    const Item *x = a, *y = b;
    return x->n != y->n ? y->n - x->n : strcmp(x->s, y->s);
}

int main(void) {
    FILE *f = fopen({{path|q}}, "rb");
    if (!f) { perror({{path|q}}); return 1; }
    fseek(f, 0, SEEK_END);
    long size = ftell(f);
    rewind(f);
    char *text = malloc((size_t)size + 1);
    text[fread(text, 1, (size_t)size, f)] = 0;
    fclose(f);
    regex_t re;
    if (regcomp(&re, {{pattern|q}}, REG_EXTENDED)) { fprintf(stderr, "invalid regex\n"); return 2; }
    Item *items = NULL;
    int n = 0, total = 0;
    regmatch_t m;
    for (char *p = text; regexec(&re, p, 1, &m, p == text ? 0 : REG_NOTBOL) == 0; p += m.rm_eo ? m.rm_eo : 1) {
        int len = (int)(m.rm_eo - m.rm_so);
        total++;
        int i;
        for (i = 0; i < n; i++) if ((int)strlen(items[i].s) == len && !strncmp(items[i].s, p + m.rm_so, (size_t)len)) break;
        if (i == n) { items = realloc(items, (size_t)(n + 1) * sizeof *items); items[n++] = (Item){strndup(p + m.rm_so, (size_t)len), 0}; }
        items[i].n++;
        if (!*p) break;
    }
    qsort(items, (size_t)n, sizeof *items, cmp);
    printf("%d matches, %d unique\n", total, n);
    for (int i = 0; i < n && i < {{limit}}; i++) printf("%5d  %s\n", items[i].n, items[i].s);
    return 0;
}
