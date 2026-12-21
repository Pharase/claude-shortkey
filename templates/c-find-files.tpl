{
  "id": "c-find-files",
  "lang": "c",
  "family": "find-files",
  "desc": "C (POSIX nftw): find files by extension and minimum size, largest first",
  "tags": [
    "find",
    "files",
    "search",
    "size",
    "large",
    "walk",
    "directory",
    "folder",
    "list"
  ],
  "vars": {
    "root": {
      "default": "."
    },
    "ext": {
      "default": "",
      "desc": "e.g. log; empty = all"
    },
    "min_kb": {
      "default": 0,
      "type": "int"
    },
    "limit": {
      "default": 20,
      "type": "int"
    }
  }
}
---
#define _GNU_SOURCE

#include <ftw.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct { long long size; char *path; } Hit;
static Hit *hits;
static size_t nhits, cap;

static int visit(const char *p, const struct stat *st, int type, struct FTW *ftw) {
    (void)ftw;
    if (type != FTW_F || st->st_size < {{min_kb}} * 1024LL) return 0;
    const char *ext = {{ext|q}};
    if (*ext == '.') ext++;
    if (*ext) {
        const char *dot = strrchr(p, '.');
        if (!dot || strcmp(dot + 1, ext) != 0) return 0;
    }
    if (nhits == cap) hits = realloc(hits, (cap = cap ? cap * 2 : 256) * sizeof *hits);
    hits[nhits++] = (Hit){st->st_size, strdup(p)};
    return 0;
}

static int bysize(const void *a, const void *b) {
    long long x = ((const Hit *)a)->size, y = ((const Hit *)b)->size;
    return (x < y) - (x > y);
}

int main(void) {
    if (nftw({{root|q}}, visit, 32, FTW_PHYS) != 0) { perror("nftw"); return 1; }
    qsort(hits, nhits, sizeof *hits, bysize);
    printf("%zu files\n", nhits);
    for (size_t i = 0; i < nhits && i < (size_t){{limit}}; i++) printf("%10.1f KB  %s\n", hits[i].size / 1024.0, hits[i].path);
    return 0;
}
