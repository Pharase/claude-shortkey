{
  "id": "cs-http-get",
  "lang": "csharp",
  "family": "http-get",
  "desc": "C#: HTTP GET a URL with HttpClient and print status and pretty JSON/body",
  "tags": [
    "http",
    "get",
    "fetch",
    "request",
    "url",
    "api",
    "download",
    "web",
    "csharp",
    "dotnet"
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
using System.Text.Json;
using System.Text.Json.Nodes;

using var http = new HttpClient { Timeout = TimeSpan.FromSeconds({{timeout}}) };
http.DefaultRequestHeaders.UserAgent.ParseAdd("claude-shortkey");
var res = await http.GetAsync({{url|q}});
var body = await res.Content.ReadAsStringAsync();
Console.WriteLine($"status: {(int)res.StatusCode} | {res.Content.Headers.ContentType}");
try { body = JsonNode.Parse(body)!.ToJsonString(new JsonSerializerOptions { WriteIndented = true }); } catch (JsonException) { }
int max = {{max_chars}};
Console.WriteLine(body.Length > max ? body[..max] + "\n...[truncated]" : body);
