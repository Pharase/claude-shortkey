{
  "id": "gas-http-get",
  "lang": "appsscript",
  "family": "http-get",
  "desc": "Apps Script: fetch a URL with UrlFetchApp (GET/POST JSON) and log status and pretty body",
  "tags": ["http", "fetch", "get", "post", "request", "api", "json", "url", "urlfetchapp"],
  "untested": true,
  "entry": "main",
  "vars": {
    "url": {"default": "https://httpbin.org/get", "desc": "URL to fetch"},
    "method": {"default": "GET"},
    "body": {"default": null, "desc": "object sent as JSON (POST/PUT)"},
    "max_chars": {"default": 2000, "type": "int", "desc": "truncate logged body"}
  }
}
---
// Run main() from the Apps Script editor. Logs go to the Executions panel.
const URL = {{url|q}};
const METHOD = {{method|q}};
const BODY = {{body|json}};
const MAX_CHARS = {{max_chars}};

function main() {
  const options = { method: METHOD.toLowerCase(), muteHttpExceptions: true, followRedirects: true };
  if (BODY !== null) {
    options.contentType = "application/json";
    options.payload = JSON.stringify(BODY);
  }
  const res = UrlFetchApp.fetch(URL, options);
  const headers = res.getHeaders();
  console.log("status: " + res.getResponseCode() + " | " + (headers["Content-Type"] || headers["content-type"] || ""));
  let out = res.getContentText();
  try { out = JSON.stringify(JSON.parse(out), null, 2); } catch (e) { /* not JSON: log as text */ }
  console.log(out.length > MAX_CHARS ? out.slice(0, MAX_CHARS) + "\n...[truncated]" : out);
  return res.getResponseCode();
}
