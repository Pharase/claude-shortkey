{
  "id": "c-word-freq",
  "lang": "c",
  "family": "word-freq",
  "desc": "C: word frequency (ASCII letters) and text stats for a file",
  "tags": [
    "word",
    "frequency",
    "count",
    "text",
    "statistics",
    "words",
    "top"
  ],
  "vars": {
    "path": {
      "default": "input.txt"
    },
    "top": {
      "default": 20,
      "type": "int"
    },
    "min_len": {
      "default": 3,
      "type": "int"
    }
  }
}
---
#define _GNU_SOURCE

#include <ctype.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct { char *w; long n; } Entry;
#define CAP (1 << 16)
static Entry table[CAP];

static unsigned long hash(const char *s) { unsigned long h = 5381; while (*s) h = h * 33 + (unsigned char)*s++; return h; }

static int cmp(const void *a, const void *b) {
    const Entry *x = a, *y = b;
    if (x->n != y->n) return (y->n > x->n) - (y->n < x->n);
    return strcmp(x->w ? x->w : "", y->w ? y->w : "");
}

int main(void) {
    FILE *f = fopen({{path|q}}, "r");
    if (!f) { perror({{path|q}}); return 1; }
    char word[256];
    int len = 0, c;
    long chars = 0, lines = 0, words = 0, unique = 0;
    do {
        c = fgetc(f);
        if (c != EOF) { chars++; if (c == '\n') lines++; }
        if (c != EOF && isalpha(c)) { if (len < 255) word[len++] = (char)tolower(c); continue; }
        if (!len) continue;
        word[len] = 0;
        words++;
        unsigned long i = hash(word) & (CAP - 1);
        while (table[i].w && strcmp(table[i].w, word)) i = (i + 1) & (CAP - 1);
        if (!table[i].w) { table[i].w = strdup(word); unique++; }
        table[i].n++;
        len = 0;
    } while (c != EOF);
    fclose(f);
    printf("chars=%ld lines=%ld words=%ld unique=%ld\n", chars, lines, words, unique);
    for (int i = 0; i < CAP; i++) if (table[i].w && strlen(table[i].w) < {{min_len}}) table[i].n = 0;
    qsort(table, CAP, sizeof *table, cmp);
    for (int i = 0; i < {{top}} && table[i].n > 0; i++) printf("%6ld  %s\n", table[i].n, table[i].w);
    return 0;
}
