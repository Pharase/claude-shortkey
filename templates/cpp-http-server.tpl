{
  "id": "cpp-http-server",
  "lang": "cpp",
  "family": "http-server",
  "desc": "C++ (POSIX sockets): JSON HTTP API server with /health and in-memory GET/POST",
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
#include <netinet/in.h>
#include <sys/socket.h>
#include <unistd.h>
#include <iostream>
#include <string>
#include <vector>

int main() {
    const int port = {{port}};
    const std::string resource = std::string("/") + {{resource|q}};
    std::vector<std::string> store;
    int srv = socket(AF_INET, SOCK_STREAM, 0), one = 1;
    setsockopt(srv, SOL_SOCKET, SO_REUSEADDR, &one, sizeof one);
    sockaddr_in a{};
    a.sin_family = AF_INET;
    a.sin_port = htons(static_cast<unsigned short>(port));
    a.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    if (bind(srv, reinterpret_cast<sockaddr *>(&a), sizeof a) || listen(srv, 16)) { perror("bind/listen"); return 1; }
    std::cout << "listening on http://localhost:" << port << " (GET /health, GET/POST " << resource << ")" << std::endl;
    for (;;) {
        int fd = accept(srv, nullptr, nullptr);
        if (fd < 0) continue;
        std::string req;
        char buf[8192];
        ssize_t n;
        size_t need = std::string::npos;
        while ((n = read(fd, buf, sizeof buf)) > 0) {
            req.append(buf, static_cast<size_t>(n));
            auto sep = req.find("\r\n\r\n");
            if (sep == std::string::npos) continue;
            if (need == std::string::npos) {
                size_t clen = 0;
                for (auto key : {"Content-Length:", "content-length:"})
                    if (auto p = req.find(key); p != std::string::npos && p < sep) clen = std::stoul(req.substr(p + 15));
                need = sep + 4 + clen;
            }
            if (req.size() >= need) break;
        }
        std::string method = req.substr(0, req.find(' '));
        std::string path = req.substr(method.size() + 1, req.find(' ', method.size() + 1) - method.size() - 1);
        auto sep = req.find("\r\n\r\n");
        std::string body = sep == std::string::npos ? "" : req.substr(sep + 4);
        int code;
        std::string out;
        if (path == "/health") { code = 200; out = R"({"ok":true})"; }
        else if (path != resource) { code = 404; out = R"({"error":"not found"})"; }
        else if (method == "GET") {
            out = "[";
            for (size_t i = 0; i < store.size(); ++i) out += (i ? "," : "") + store[i];
            out += "]";
            code = 200;
        } else if (method == "POST" && !body.empty() && body.front() == '{' && body.back() == '}') {
            std::string inner = body.substr(1, body.size() - 2);
            out = "{\"id\":" + std::to_string(store.size() + 1) + (inner.find_first_not_of(" ") == std::string::npos ? "" : "," + inner) + "}";
            store.push_back(out);
            code = 201;
        } else if (method == "POST") { code = 400; out = R"({"error":"send a JSON object"})"; }
        else { code = 405; out = R"({"error":"method not allowed"})"; }
        std::string resp = "HTTP/1.1 " + std::to_string(code) + " X\r\nContent-Type: application/json\r\nContent-Length: " +
                           std::to_string(out.size()) + "\r\nConnection: close\r\n\r\n" + out;
        if (write(fd, resp.data(), resp.size()) < 0) perror("write");
        close(fd);
    }
}
