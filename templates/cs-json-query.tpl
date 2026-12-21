{
  "id": "cs-json-query",
  "lang": "csharp",
  "family": "json-query",
  "desc": "C#: read a JSON file and print the value at a dotted path (items.0.name, items.*.id)",
  "tags": [
    "json",
    "query",
    "read",
    "parse",
    "path",
    "extract",
    "jq",
    "value"
  ],
  "vars": {
    "path": {
      "default": "data.json"
    },
    "query": {
      "default": "items.0.name"
    }
  }
}
---
using System.Text.Json;
using System.Text.Json.Nodes;

JsonNode? Get(JsonNode? node, string[] parts)
{
    if (parts.Length == 0 || node is null) return node;
    var (head, rest) = (parts[0], parts[1..]);
    if (head == "*")
    {
        var items = node is JsonArray a ? a.ToList() : node.AsObject().Select(kv => kv.Value).ToList();
        return new JsonArray(items.Select(x => Get(x, rest)?.DeepClone()).ToArray());
    }
    return Get(node is JsonArray arr ? arr[int.Parse(head)] : node[head], rest);
}

var data = JsonNode.Parse(File.ReadAllText({{path|q}}));
var result = Get(data, {{query|q}}.Split('.', StringSplitOptions.RemoveEmptyEntries));
Console.WriteLine(result?.ToJsonString(new JsonSerializerOptions { WriteIndented = true }) ?? "null");
