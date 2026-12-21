{
  "id": "kt-http-get",
  "lang": "kotlin",
  "family": "http-get",
  "desc": "Kotlin script: HTTP GET a URL with java.net.http and print status and body",
  "tags": [
    "http",
    "get",
    "fetch",
    "request",
    "url",
    "api",
    "download",
    "web",
    "kotlin"
  ],
  "vars": {
    "url": {
      "default": "https://httpbin.org/get"
    },
    "timeout": {
      "default": 10,
      "type": "int"
    },
    "max_chars": {
      "default": 2000,
      "type": "int"
    }
  }
}
---
import java.net.URI
import java.net.http.HttpClient
import java.net.http.HttpRequest
import java.net.http.HttpResponse
import java.time.Duration

val client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds({{timeout}}L))
    .followRedirects(HttpClient.Redirect.NORMAL).build()
val req = HttpRequest.newBuilder(URI.create({{url|q}})).timeout(Duration.ofSeconds({{timeout}}L))
    .header("User-Agent", "claude-shortkey").GET().build()
val res = client.send(req, HttpResponse.BodyHandlers.ofString())
println("status: ${res.statusCode()} | ${res.headers().firstValue("content-type").orElse("")}")
val body = res.body()
val max = {{max_chars}}
println(if (body.length > max) body.take(max) + "\n...[truncated]" else body)
