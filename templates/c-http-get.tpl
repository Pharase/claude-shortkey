{
  "id": "c-http-get",
  "lang": "c",
  "family": "http-get",
  "desc": "C (POSIX sockets): HTTP GET an http:// URL and print status and body",
  "tags": [
    "http",
    "get",
    "fetch",
    "request",
    "url",
    "api",
    "download",
    "web",
    "c",
    "socket"
  ],
  "vars": {
    "url": {
      "default": "http://httpbin.org/get",
      "desc": "http:// only; https needs libcurl"
    },
    "max_chars": {
      "default": 2000,
      "type": "int"
    }
  }
}
---
#define _GNU_SOURCE

#include <netdb.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>

int main(void) {
    const char *url = {{url|q}};
    if (strncmp(url, "http://", 7) != 0) {
        fprintf(stderr, "only http:// URLs are supported here (use libcurl for https)\n");
        return 2;
    }
    char host[256] = {0}, port[16] = "80";
    const char *h = url + 7, *slash = strchr(h, '/'), *path = slash ? slash : "/";
    size_t hl = slash ? (size_t)(slash - h) : strlen(h);
    if (hl >= sizeof host) return 2;
    memcpy(host, h, hl);
    char *colon = strchr(host, ':');
    if (colon) { *colon = 0; snprintf(port, sizeof port, "%s", colon + 1); }

    struct addrinfo hints = {0}, *ai;
    hints.ai_socktype = SOCK_STREAM;
    if (getaddrinfo(host, port, &hints, &ai) != 0) { fprintf(stderr, "cannot resolve %s\n", host); return 1; }
    int fd = socket(ai->ai_family, ai->ai_socktype, ai->ai_protocol);
    if (fd < 0 || connect(fd, ai->ai_addr, ai->ai_addrlen) != 0) { perror("connect"); return 1; }
    freeaddrinfo(ai);

    char req[2048];
    int n = snprintf(req, sizeof req,
                     "GET %s HTTP/1.0\r\nHost: %s\r\nUser-Agent: claude-shortkey\r\nConnection: close\r\n\r\n", path, host);
    if (write(fd, req, (size_t)n) != n) { perror("write"); return 1; }

    size_t cap = 1 << 16, len = 0;
    char *buf = malloc(cap);
    ssize_t r;
    while ((r = read(fd, buf + len, cap - len - 1)) > 0) {
        len += (size_t)r;
        if (len + 1 >= cap) buf = realloc(buf, cap *= 2);
    }
    buf[len] = 0;
    close(fd);

    char *eol = strstr(buf, "\r\n"), *body = strstr(buf, "\r\n\r\n");
    if (eol) printf("status: %.*s\n", (int)(eol - buf), buf);
    body = body ? body + 4 : buf;
    size_t max = {{max_chars}};
    if (strlen(body) > max) printf("%.*s\n...[truncated]\n", (int)max, body);
    else printf("%s\n", body);
    free(buf);
    return 0;
}
