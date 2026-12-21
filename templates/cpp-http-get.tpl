{
  "id": "cpp-http-get",
  "lang": "cpp",
  "family": "http-get",
  "desc": "C++ (POSIX sockets): HTTP GET an http:// URL and print status and body",
  "tags": [
    "http",
    "get",
    "fetch",
    "request",
    "url",
    "api",
    "download",
    "web",
    "cpp",
    "socket"
  ],
  "vars": {
    "url": {
      "default": "http://httpbin.org/get",
      "desc": "http:// only; https needs a library"
    },
    "max_chars": {
      "default": 2000,
      "type": "int"
    }
  }
}
---
#include <netdb.h>
#include <sys/socket.h>
#include <unistd.h>
#include <iostream>
#include <string>

int main() {
    std::string url = {{url|q}};
    if (url.rfind("http://", 0) != 0) { std::cerr << "only http:// URLs are supported here\n"; return 2; }
    std::string rest = url.substr(7), path = "/", port = "80";
    if (auto s = rest.find('/'); s != std::string::npos) { path = rest.substr(s); rest = rest.substr(0, s); }
    std::string host = rest;
    if (auto c = rest.find(':'); c != std::string::npos) { host = rest.substr(0, c); port = rest.substr(c + 1); }
    addrinfo hints{}, *ai = nullptr;
    hints.ai_socktype = SOCK_STREAM;
    if (getaddrinfo(host.c_str(), port.c_str(), &hints, &ai) != 0) { std::cerr << "cannot resolve " << host << "\n"; return 1; }
    int fd = socket(ai->ai_family, ai->ai_socktype, ai->ai_protocol);
    if (fd < 0 || connect(fd, ai->ai_addr, ai->ai_addrlen) != 0) { perror("connect"); return 1; }
    freeaddrinfo(ai);
    std::string req = "GET " + path + " HTTP/1.0\r\nHost: " + host + "\r\nUser-Agent: claude-shortkey\r\nConnection: close\r\n\r\n";
    if (write(fd, req.data(), req.size()) < 0) { perror("write"); return 1; }
    std::string resp;
    char buf[8192];
    ssize_t n;
    while ((n = read(fd, buf, sizeof buf)) > 0) resp.append(buf, static_cast<size_t>(n));
    close(fd);
    auto sep = resp.find("\r\n\r\n");
    std::string body = sep == std::string::npos ? resp : resp.substr(sep + 4);
    std::cout << "status: " << resp.substr(0, resp.find("\r\n")) << "\n";
    size_t max = {{max_chars}};
    std::cout << (body.size() > max ? body.substr(0, max) + "\n...[truncated]" : body) << "\n";
}
