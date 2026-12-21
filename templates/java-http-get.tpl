{
  "id": "java-http-get",
  "lang": "java",
  "family": "http-get",
  "desc": "Java: HTTP GET a URL with java.net.http and print status and body",
  "tags": [
    "http",
    "get",
    "fetch",
    "request",
    "url",
    "api",
    "download",
    "web",
    "java"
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
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;

class Main {
    public static void main(String[] args) throws Exception {
        var client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds({{timeout}}))
                .followRedirects(HttpClient.Redirect.NORMAL).build();
        var req = HttpRequest.newBuilder(URI.create({{url|q}})).timeout(Duration.ofSeconds({{timeout}}))
                .header("User-Agent", "claude-shortkey").GET().build();
        var res = client.send(req, HttpResponse.BodyHandlers.ofString());
        System.out.println("status: " + res.statusCode() + " | " + res.headers().firstValue("content-type").orElse(""));
        String body = res.body();
        int max = {{max_chars}};
        System.out.println(body.length() > max ? body.substring(0, max) + "\n...[truncated]" : body);
    }
}
