{
  "id": "gas-http-server",
  "lang": "appsscript",
  "family": "http-server",
  "desc": "Apps Script web app JSON API: doGet/doPost with health check and a small stored collection",
  "tags": ["http", "server", "api", "rest", "json", "webapp", "doget", "dopost", "endpoint", "backend"],
  "untested": true,
  "entry": "doGet",
  "next_step": "Apps Script web app: `clasp push`, then Deploy > New deployment > Web app in the editor (or `clasp deploy`), and call the /exec URL with ?path=health. See docs/apps-script.md.",
  "vars": {
    "resource": {"default": "items", "desc": "name of the collection"},
    "max_bytes": {"default": 8000, "type": "int", "desc": "stop accepting items past this size (script properties hold about 9 KB per value)"}
  }
}
---
// Deploy > New deployment > Web app, then call the /exec URL.
//   GET  ?path=health  -> {"ok": true}
//   GET               -> the stored list
//   POST JSON object  -> adds one item (POST from code: follow the 302 redirect)
// Web apps always answer HTTP 200, so errors come back as {"error": ...}.
// Access: keep the deployment to "Only myself", or set the script property API_TOKEN; every request must
// then send ?token=<that value>. Data is kept in script properties: use a Sheet for more than a few KB.
const RESOURCE = {{resource|q}};
const MAX_BYTES = {{max_bytes}};
const STORE_KEY = "shortkey:" + RESOURCE;

function doGet(e) {
  if (!authorized_(e)) return json_({ error: "unauthorized" });
  const path = (e && e.pathInfo) || (e && e.parameter && e.parameter.path) || "";
  if (path === "health") return json_({ ok: true });
  if (path === "" || path === RESOURCE) return json_({ [RESOURCE]: load_() });
  return json_({ error: "not found", path: path });
}

function doPost(e) {
  if (!authorized_(e)) return json_({ error: "unauthorized" });
  let item;
  try {
    item = JSON.parse((e && e.postData && e.postData.contents) || "{}");
  } catch (err) {
    return json_({ error: "body must be JSON" });
  }
  if (item === null || typeof item !== "object" || Array.isArray(item)) return json_({ error: "body must be a JSON object" });
  const lock = LockService.getScriptLock();
  lock.waitLock(10000);
  try {
    const items = load_();
    item.id = items.reduce((max, it) => Math.max(max, Number(it.id) || 0), 0) + 1;
    items.push(item);
    const text = JSON.stringify(items);
    if (text.length > MAX_BYTES) return json_({ error: "store is full", limit: MAX_BYTES });
    PropertiesService.getScriptProperties().setProperty(STORE_KEY, text);
    return json_({ created: item });
  } finally {
    lock.releaseLock();
  }
}

function authorized_(e) {
  const token = PropertiesService.getScriptProperties().getProperty("API_TOKEN");
  return !token || (e && e.parameter && e.parameter.token) === token;
}

function load_() {
  return JSON.parse(PropertiesService.getScriptProperties().getProperty(STORE_KEY) || "[]");
}

function json_(obj) {
  return ContentService.createTextOutput(JSON.stringify(obj)).setMimeType(ContentService.MimeType.JSON);
}
