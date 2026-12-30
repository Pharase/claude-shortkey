{
  "id": "c-http-server",
  "lang": "c",
  "family": "http-server",
  "desc": "C (POSIX sockets): JSON HTTP API server with /health and in-memory GET/POST",
  "tags": [
    "http",
    "server",
    "api",
    "rest",
    "json",
    "endpoint",
    "backend",
    "serve"
  ],
  "autorun": false,
  "vars": {
    "port": {
      "default": 8080,
      "type": "int"
    },
    "resource": {
      "default": "items"
    }
  }
}
---
#define _GNU_SOURCE

#include <netinet/in.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>

#define MAXITEMS 1000
static char *store[MAXITEMS];
static int nstore = 0;

static void reply(int fd, int code, const char *body) {
    char head[256];
    int n = snprintf(head, sizeof head, "HTTP/1.1 %d X\r\nContent-Type: application/json\r\nContent-Length: %zu\r\nConnection: close\r\n\r\n", code, strlen(body));
    if (write(fd, head, (size_t)n) < 0 || write(fd, body, strlen(body)) < 0) perror("write");
}

int main(void) {
    int port = {{port}};
    char resource[256];
    snprintf(resource, sizeof resource, "/%s", {{resource|q}});
    int srv = socket(AF_INET, SOCK_STREAM, 0), one = 1;
    setsockopt(srv, SOL_SOCKET, SO_REUSEADDR, &one, sizeof one);
    struct sockaddr_in a = {.sin_family = AF_INET, .sin_port = htons((unsigned short)port), .sin_addr.s_addr = htonl(INADDR_LOOPBACK)};
    if (bind(srv, (struct sockaddr *)&a, sizeof a) || listen(srv, 16)) { perror("bind/listen"); return 1; }
    printf("listening on http://localhost:%d (GET /health, GET/POST %s)\n", port, resource);
    fflush(stdout);
    static char req[65536];
    for (;;) {
        int fd = accept(srv, NULL, NULL);
        if (fd < 0) continue;
        size_t len = 0;
        ssize_t r;
        char *body = NULL;
        long clen = 0;
        while (len < sizeof req - 1 && (r = read(fd, req + len, sizeof req - 1 - len)) > 0) {
            len += (size_t)r;
            req[len] = 0;
            if (!body && (body = strstr(req, "\r\n\r\n"))) {
                body += 4;
                char *cl = strcasestr(req, "content-length:");
                clen = cl ? atol(cl + 15) : 0;
            }
            if (body && (long)(len - (size_t)(body - req)) >= clen) break;
        }
        char method[16] = {0}, path[512] = {0};
        sscanf(req, "%15s %511s", method, path);
        if (!strcmp(path, "/health")) reply(fd, 200, "{\"ok\":true}");
        else if (strcmp(path, resource)) reply(fd, 404, "{\"error\":\"not found\"}");
        else if (!strcmp(method, "GET")) {
            size_t total = 3;
            for (int i = 0; i < nstore; i++) total += strlen(store[i]) + 1;
            char *out = malloc(total);
            strcpy(out, "[");
            for (int i = 0; i < nstore; i++) { if (i) strcat(out, ","); strcat(out, store[i]); }
            strcat(out, "]");
            reply(fd, 200, out);
            free(out);
        } else if (!strcmp(method, "POST") && body && body[0] == '{' && nstore < MAXITEMS) {
            body[clen] = 0;
            char *end = strrchr(body, '}');
            if (end) *end = 0;
            char *inner = body + 1;
            while (*inner == ' ') inner++;
            char *item = malloc(strlen(inner) + 32);
            sprintf(item, "{\"id\":%d%s%s}", nstore + 1, *inner ? "," : "", inner);
            store[nstore++] = item;
            reply(fd, 201, item);
        } else if (!strcmp(method, "POST")) reply(fd, 400, "{\"error\":\"send a JSON object\"}");
        else reply(fd, 405, "{\"error\":\"method not allowed\"}");
        close(fd);
    }
}
