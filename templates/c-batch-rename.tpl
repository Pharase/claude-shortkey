{
  "id": "c-batch-rename",
  "lang": "c",
  "family": "batch-rename",
  "desc": "C (POSIX): batch rename files in a folder by text find/replace (dry run by default)",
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
#define _GNU_SOURCE

#include <dirent.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>

static void replace_all(const char *s, const char *find, const char *repl, char *out, size_t cap) {
    size_t fl = strlen(find), o = 0;
    while (*s && o + 1 < cap) {
        if (fl && !strncmp(s, find, fl)) { o += (size_t)snprintf(out + o, cap - o, "%s", repl); s += fl; }
        else out[o++] = *s++;
    }
    out[o < cap ? o : cap - 1] = 0;
}

int main(void) {
    const char *dir = {{folder|q}}, *find = {{find|q}}, *repl = {{replace|q}};
    int apply = {{apply}} == 1, n = 0;
    struct dirent **list;
    int k = scandir(dir, &list, NULL, alphasort);
    if (k < 0) { perror(dir); return 1; }
    for (int i = 0; i < k; i++) {
        char from[4096], to[4096], name[1024];
        struct stat st;
        snprintf(from, sizeof from, "%s/%s", dir, list[i]->d_name);
        if (stat(from, &st) || !S_ISREG(st.st_mode) || !strstr(list[i]->d_name, find)) continue;
        replace_all(list[i]->d_name, find, repl, name, sizeof name);
        snprintf(to, sizeof to, "%s/%s", dir, name);
        if (!stat(to, &st)) { printf("SKIP (exists) %s -> %s\n", list[i]->d_name, name); continue; }
        printf("%s: %s -> %s\n", apply ? "RENAMED" : "would rename", list[i]->d_name, name);
        if (apply && rename(from, to)) perror("rename");
        n++;
    }
    printf("%d file(s) %s\n", n, apply ? "renamed" : "to rename (dry run; set apply=1)");
    return 0;
}
