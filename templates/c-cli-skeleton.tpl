{
  "id": "c-cli-skeleton",
  "lang": "c",
  "family": "cli-skeleton",
  "desc": "C: command-line tool skeleton with getopt_long (-o/--output, -v, -h)",
  "tags": [
    "cli",
    "command",
    "line",
    "args",
    "arguments",
    "skeleton",
    "boilerplate",
    "options",
    "getopt"
  ],
  "run_args": [
    "--help"
  ],
  "vars": {
    "name": {
      "default": "mytool"
    },
    "description": {
      "default": "Process an input file."
    }
  }
}
---
#define _GNU_SOURCE

#include <getopt.h>
#include <stdio.h>
#include <stdlib.h>

static void usage(void) {
    printf("usage: %s [-o OUTPUT] [-v] INPUT\n%s\n", {{name|q}}, {{description|q}});
    exit(0);
}

int main(int argc, char **argv) {
    const char *output = NULL;
    int verbose = 0, c;
    static struct option opts[] = {
        {"output", required_argument, 0, 'o'}, {"verbose", no_argument, 0, 'v'}, {"help", no_argument, 0, 'h'}, {0, 0, 0, 0}};
    while ((c = getopt_long(argc, argv, "o:vh", opts, NULL)) != -1) {
        if (c == 'o') output = optarg;
        else if (c == 'v') verbose = 1;
        else usage();
    }
    if (optind >= argc) usage();
    FILE *in = fopen(argv[optind], "rb");
    if (!in) { perror(argv[optind]); return 1; }
    FILE *out = output ? fopen(output, "wb") : stdout;
    if (!out) { perror(output); return 1; }
    char buf[8192];
    size_t n;
    while ((n = fread(buf, 1, sizeof buf, in)) > 0) fwrite(buf, 1, n, out); /* TODO: transform */
    fclose(in);
    if (output) { fclose(out); if (verbose) fprintf(stderr, "wrote %s\n", output); }
    return 0;
}
