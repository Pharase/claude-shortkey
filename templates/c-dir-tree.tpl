{
  "id": "c-dir-tree",
  "lang": "c",
  "family": "dir-tree",
  "desc": "C (POSIX): print a folder as a tree up to a depth",
  "tags": [
    "tree",
    "directory",
    "folder",
    "structure",
    "list",
    "walk",
    "dirs"
  ],
  "vars": {
    "root": {
      "default": "."
    },
    "max_depth": {
      "default": 3,
      "type": "int"
    },
    "show_hidden": {
      "default": 0,
      "type": "int"
    }
  }
}
---
#define _GNU_SOURCE

#include <dirent.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>

static int count = 0;

static int visible(const struct dirent *e) {
    if (!strcmp(e->d_name, ".") || !strcmp(e->d_name, "..")) return 0;
    return {{show_hidden}} || e->d_name[0] != '.';
}

static void walk(const char *dir, const char *prefix, int depth) {
    if (depth >= {{max_depth}}) return;
    struct dirent **list;
    int n = scandir(dir, &list, visible, alphasort);
    if (n < 0) return;
    for (int i = 0; i < n; i++) {
        char path[4096], next[4096];
        struct stat st;
        int last = i == n - 1;
        snprintf(path, sizeof path, "%s/%s", dir, list[i]->d_name);
        int is_dir = stat(path, &st) == 0 && S_ISDIR(st.st_mode);
        printf("%s%s%s%s\n", prefix, last ? "└── " : "├── ", list[i]->d_name, is_dir ? "/" : "");
        count++;
        if (is_dir) {
            snprintf(next, sizeof next, "%s%s", prefix, last ? "    " : "│   ");
            walk(path, next, depth + 1);
        }
        free(list[i]);
    }
    free(list);
}

int main(void) {
    printf("%s\n", {{root|q}});
    walk({{root|q}}, "", 0);
    printf("%d entries\n", count);
    return 0;
}
