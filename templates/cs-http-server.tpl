{
  "id": "cs-http-server",
  "lang": "csharp",
  "family": "http-server",
  "desc": "C#: JSON HTTP API server (HttpListener) with /health and in-memory GET/POST",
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
using System.Net;
using System.Text;
using System.Text.Json.Nodes;

int port = {{port}};
string resource = "/" + {{resource|q}};
var store = new JsonArray();
var listener = new HttpListener();
listener.Prefixes.Add($"http://localhost:{port}/");
listener.Prefixes.Add($"http://127.0.0.1:{port}/");
listener.Start();
Console.WriteLine($"listening on http://localhost:{port} (GET /health, GET/POST {resource})");
while (true)
{
    var ctx = await listener.GetContextAsync();
    var (req, res) = (ctx.Request, ctx.Response);
    var path = req.Url!.AbsolutePath;
    (int code, string body) reply;
    if (path == "/health") reply = (200, "{\"ok\":true}");
    else if (path != resource) reply = (404, "{\"error\":\"not found\"}");
    else if (req.HttpMethod == "GET") reply = (200, store.ToJsonString());
    else if (req.HttpMethod == "POST")
    {
        using var sr = new StreamReader(req.InputStream);
        try
        {
            var item = JsonNode.Parse(await sr.ReadToEndAsync())!.AsObject();
            item["id"] = store.Count + 1;
            store.Add(item);
            reply = (201, item.ToJsonString());
        }
        catch (Exception) { reply = (400, "{\"error\":\"send a JSON object\"}"); }
    }
    else reply = (405, "{\"error\":\"method not allowed\"}");
    var bytes = Encoding.UTF8.GetBytes(reply.body);
    res.StatusCode = reply.code;
    res.ContentType = "application/json";
    res.ContentLength64 = bytes.Length;
    await res.OutputStream.WriteAsync(bytes);
    res.Close();
}
