{
  "id": "gas-http-server",
  "lang": "appsscript",
  "family": "http-server",
  "desc": "Apps Script web app JSON API: doGet/doPost with health check and a small stored collection",
  "tags": ["http", "server", "api", "rest", "json", "webapp", "doget", "dopost", "endpoint", "backend"],
  "untested": true,
  "entry": "doGet",
  "vars": {
    "resource": {"default": "items", "desc": "name of the collection"}
  }
}
---
// Deploy > New deployment > Web app, then call the /exec URL.
//   GET  ?path=health  -> {"ok": true}
//   GET               -> the stored list
//   POST JSON body    -> adds one item (POST from code: follow the 302 redirect)
// Web apps always answer HTTP 200, so errors come back as {"error": ...}.
// Data is kept in script properties (about 9 KB per value): use a Sheet for more.
const RESOURCE = {{resource|q}};
const STORE_KEY = "shortkey:" + RESOURCE;

function doGet(e) {
  const path = (e && e.pathInfo) || (e && e.parameter && e.parameter.path) || "";
  if (path === "health") return json_({ ok: true });
  if (path === "" || path === RESOURCE) return json_({ [RESOURCE]: load_() });
  return json_({ error: "not found", path: path });
}

function doPost(e) {
  let item;
  try {
    item = JSON.parse((e && e.postData && e.postData.contents) || "{}");
  } catch (err) {
    return json_({ error: "body must be JSON" });
  }
  const lock = LockService.getScriptLock();
  lock.waitLock(10000);
  try {
    const items = load_();
    item.id = items.length ? Number(items[items.length - 1].id) + 1 : 1;
    items.push(item);
    PropertiesService.getScriptProperties().setProperty(STORE_KEY, JSON.stringify(items));
    return json_({ created: item });
  } finally {
    lock.releaseLock();
  }
}

function load_() {
  return JSON.parse(PropertiesService.getScriptProperties().getProperty(STORE_KEY) || "[]");
}

function json_(obj) {
  return ContentService.createTextOutput(JSON.stringify(obj)).setMimeType(ContentService.MimeType.JSON);
}
