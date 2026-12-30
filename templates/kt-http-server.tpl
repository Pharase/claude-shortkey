{
  "id": "kt-http-server",
  "lang": "kotlin",
  "family": "http-server",
  "desc": "Kotlin script: JSON HTTP API server (com.sun.net.httpserver) with /health and in-memory GET/POST",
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
import com.sun.net.httpserver.HttpExchange
import com.sun.net.httpserver.HttpServer
import java.net.InetSocketAddress

val port = {{port}}
val resource = "/" + {{resource|q}}
val store = java.util.Collections.synchronizedList(mutableListOf<String>())

fun send(ex: HttpExchange, code: Int, body: String) {
    val b = body.toByteArray()
    ex.responseHeaders.set("Content-Type", "application/json")
    ex.sendResponseHeaders(code, b.size.toLong())
    ex.responseBody.use { it.write(b) }
}

val server = HttpServer.create(InetSocketAddress("127.0.0.1", port), 0)
server.createContext("/health") { send(it, 200, """{"ok":true}""") }
server.createContext(resource) { ex ->
    when (ex.requestMethod) {
        "GET" -> send(ex, 200, store.joinToString(",", "[", "]"))
        "POST" -> {
            val body = ex.requestBody.readBytes().decodeToString().trim()
            if (!body.startsWith("{") || !body.endsWith("}")) send(ex, 400, """{"error":"send a JSON object"}""")
            else {
                val inner = body.substring(1, body.length - 1).trim()
                val item = "{\"id\":" + (store.size + 1) + (if (inner.isEmpty()) "" else ",$inner") + "}"
                store.add(item)
                send(ex, 201, item)
            }
        }
        else -> send(ex, 405, """{"error":"method not allowed"}""")
    }
}
server.start()
println("listening on http://localhost:$port (GET /health, GET/POST $resource)")
Thread.currentThread().join()
