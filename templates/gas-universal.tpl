{
  "id": "gas-universal",
  "lang": "appsscript",
  "desc": "Google Apps Script (V8) universal skeleton: sheet/row helpers, script properties, main() with error logging",
  "tags": [
    "universal",
    "skeleton",
    "boilerplate",
    "main",
    "starter",
    "generic",
    "apps",
    "script"
  ],
  "family": "universal",
  "universal": true,
  "untested": true,
  "entry": "main",
  "body_scope": "it runs inside main(), with every Apps Script service in scope",
  "vars": {
    "summary": {
      "default": "Universal Apps Script",
      "desc": "one line, shown as a comment"
    },
    "imports": {
      "default": "",
      "desc": "extra top-level constants (Apps Script has no imports; add libraries in appsscript.json)"
    },
    "helpers": {
      "default": "",
      "desc": "extra functions; end private ones with _ so they stay out of the Run menu"
    },
    "body": {
      "default": "console.log(\"hello from Apps Script\");",
      "desc": "the core logic of main()"
    }
  }
}
---
// {{summary}}
// Google Apps Script (V8 runtime). Paste into a .gs file or push with clasp, then run main().
{{imports}}

/** A sheet by name, from the bound spreadsheet or the one with spreadsheetId. Created if missing. */
function getSheet_(name, spreadsheetId) {
  const ss = spreadsheetId ? SpreadsheetApp.openById(spreadsheetId) : SpreadsheetApp.getActiveSpreadsheet();
  if (!ss) throw new Error("no active spreadsheet: pass a spreadsheetId or bind the script to a Sheet");
  return ss.getSheetByName(name) || ss.insertSheet(name);
}

/** Rows below the header row, as objects keyed by the header. */
function readRows_(sheet) {
  const values = sheet.getDataRange().getValues();
  const header = (values.shift() || []).map(String);
  return values.map((row) => Object.fromEntries(header.map((h, i) => [h, row[i]])));
}

/** Append objects as rows, adding header columns as needed. Text starting with = is stored as text. */
function writeRows_(sheet, rows) {
  const lock = LockService.getScriptLock();
  lock.waitLock(10000);
  try {
    appendRows_(sheet, rows);
  } finally {
    lock.releaseLock();
  }
}

function appendRows_(sheet, rows) {
  const header = sheet.getLastRow() ? sheet.getRange(1, 1, 1, sheet.getLastColumn()).getValues()[0].map(String) : [];
  rows.forEach((r) => Object.keys(r).forEach((k) => { if (!header.includes(k)) header.push(k); }));
  if (!header.length) return;
  sheet.getRange(1, 1, 1, header.length).setValues([header]);
  const cell = (v) => (typeof v === "string" && v.startsWith("=") ? "'" + v : v);
  const data = rows.map((r) => header.map((k) => (k in r ? cell(r[k]) : "")));
  if (data.length) sheet.getRange(sheet.getLastRow() + 1, 1, data.length, header.length).setValues(data);
}

/** Script properties: keep IDs and keys here, never in code. */
const prop_ = (key, fallback) => PropertiesService.getScriptProperties().getProperty(key) || fallback;

{{helpers}}

function main() {
  // BODY: write only the core logic here. In scope: getSheet_(name, spreadsheetId?), readRows_(sheet),
  //   writeRows_(sheet, rows), prop_(key, fallback) and every Apps Script service (SpreadsheetApp, GmailApp,
  //   DriveApp, UrlFetchApp, CalendarApp, DocumentApp...).
  // VARS: body (required), imports and helpers (optional). Everything else stays as is.
  // RETURNS: log with console.log (Executions panel); errors are logged and re-thrown so the run shows as failed.
  try {
    {{body|indent4}}
  } catch (e) {
    console.error("error: " + ((e && e.stack) || e));
    throw e;
  }
}
