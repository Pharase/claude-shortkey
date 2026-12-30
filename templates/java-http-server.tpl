{
  "id": "java-http-server",
  "lang": "java",
  "family": "http-server",
  "desc": "Java: JSON HTTP API server (com.sun.net.httpserver) with /health and in-memory GET/POST",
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
import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;
import java.io.IOException;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.*;

class Main {
    static final List<String> store = Collections.synchronizedList(new ArrayList<>());

    static void send(HttpExchange ex, int code, String body) throws IOException {
        byte[] b = body.getBytes(StandardCharsets.UTF_8);
        ex.getResponseHeaders().set("Content-Type", "application/json");
        ex.sendResponseHeaders(code, b.length);
        try (var os = ex.getResponseBody()) { os.write(b); }
    }

    public static void main(String[] args) throws Exception {
        int port = {{port}};
        String resource = "/" + {{resource|q}};
        HttpServer s = HttpServer.create(new InetSocketAddress("127.0.0.1", port), 0);
        s.createContext("/health", ex -> send(ex, 200, "{\"ok\":true}"));
        s.createContext(resource, ex -> {
            switch (ex.getRequestMethod()) {
                case "GET" -> send(ex, 200, "[" + String.join(",", store) + "]");
                case "POST" -> {
                    String body = new String(ex.getRequestBody().readAllBytes(), StandardCharsets.UTF_8).trim();
                    if (!body.startsWith("{") || !body.endsWith("}")) { send(ex, 400, "{\"error\":\"send a JSON object\"}"); return; }
                    String inner = body.substring(1, body.length() - 1).trim();
                    String item = "{\"id\":" + (store.size() + 1) + (inner.isEmpty() ? "" : "," + inner) + "}";
                    store.add(item);
                    send(ex, 201, item);
                }
                default -> send(ex, 405, "{\"error\":\"method not allowed\"}");
            }
        });
        s.start();
        System.out.println("listening on http://localhost:" + port + " (GET /health, GET/POST " + resource + ")");
    }
}
