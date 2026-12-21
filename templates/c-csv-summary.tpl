{
  "id": "c-csv-summary",
  "lang": "c",
  "family": "csv-summary",
  "desc": "C: summarize a CSV file (rows, columns, numeric min/max/mean)",
  "tags": [
    "csv",
    "summary",
    "stats",
    "describe",
    "table",
    "data",
    "columns",
    "analyze"
  ],
  "vars": {
    "path": {
      "default": "data.csv"
    },
    "delimiter": {
      "default": ","
    }
  }
}
---
#define _GNU_SOURCE

#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define MAXC 128

static int split(char *s, char d, char **out) {
    int n = 0;
    out[n++] = s;
    for (char *p = s; *p && n < MAXC; p++)
        if (*p == d) { *p = 0; out[n++] = p + 1; }
    return n;
}

int main(void) {
    FILE *f = fopen({{path|q}}, "r");
    if (!f) { perror({{path|q}}); return 1; }
    char d = {{delimiter|q}}[0], *line = NULL, *head[MAXC], *cells[MAXC], *names = NULL;
    size_t cap = 0;
    ssize_t n;
    int ncol = 0;
    long rows = 0, cnt[MAXC] = {0}, numeric[MAXC] = {0};
    double mn[MAXC], mx[MAXC], sum[MAXC] = {0};
    while ((n = getline(&line, &cap, f)) != -1) {
        while (n > 0 && (line[n - 1] == '\n' || line[n - 1] == '\r')) line[--n] = 0;
        if (n == 0) continue;
        if (!names) { names = strdup(line); ncol = split(names, d, head); continue; }
        rows++;
        int k = split(line, d, cells);
        for (int i = 0; i < ncol && i < k; i++) {
            if (!*cells[i]) continue;
            char *end;
            double v = strtod(cells[i], &end);
            cnt[i]++;
            if (*end == 0) {
                if (numeric[i]++ == 0) mn[i] = mx[i] = v;
                mn[i] = fmin(mn[i], v); mx[i] = fmax(mx[i], v); sum[i] += v;
            }
        }
    }
    printf("rows: %ld\ncolumns (%d):", rows, ncol);
    for (int i = 0; i < ncol; i++) printf("%s %s", i ? "," : "", head[i]);
    printf("\n");
    for (int i = 0; i < ncol; i++) {
        if (cnt[i] && numeric[i] == cnt[i])
            printf("  %s: numeric min=%g max=%g mean=%.3f\n", head[i], mn[i], mx[i], sum[i] / cnt[i]);
        else
            printf("  %s: text n=%ld\n", head[i], cnt[i]);
    }
    free(line); free(names); fclose(f);
    return 0;
}
