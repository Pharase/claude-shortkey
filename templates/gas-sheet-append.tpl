{
  "id": "gas-sheet-append",
  "lang": "appsscript",
  "desc": "Apps Script: append rows (objects) to a Google Sheets tab, creating the tab and header columns as needed",
  "tags": ["sheets", "spreadsheet", "append", "insert", "rows", "log", "write", "google"],
  "untested": true,
  "entry": "main",
  "vars": {
    "spreadsheet_id": {"default": "", "desc": "empty = the spreadsheet this script is bound to"},
    "sheet": {"default": "Log"},
    "rows": {"default": [{"name": "example", "value": 1}], "desc": "list of objects; keys become columns"},
    "add_timestamp": {"default": true, "desc": "add a timestamp column"},
    "allow_formulas": {"default": false, "desc": "false = text starting with = is stored as text, not run as a formula"}
  }
}
---
// Run main(), or call appendRows_(rows) from your own code.
const SPREADSHEET_ID = {{spreadsheet_id|q}};
const SHEET = {{sheet|q}};
const ROWS = {{rows|json}};
const ADD_TIMESTAMP = {{add_timestamp|json}};
const ALLOW_FORMULAS = {{allow_formulas|json}};

function main() {
  const n = appendRows_(ROWS);
  console.log("appended " + n + " row(s) to " + SHEET);
  return n;
}

function appendRows_(rows) {
  const ss = SPREADSHEET_ID ? SpreadsheetApp.openById(SPREADSHEET_ID) : SpreadsheetApp.getActiveSpreadsheet();
  if (!ss) throw new Error("no active spreadsheet: set SPREADSHEET_ID or bind the script to a Sheet");
  const lock = LockService.getScriptLock();
  lock.waitLock(10000);
  try {
    const sh = ss.getSheetByName(SHEET) || ss.insertSheet(SHEET);
    const objs = rows.map((r) => (ADD_TIMESTAMP ? Object.assign({ timestamp: new Date() }, r) : r));
    const header = sh.getLastRow() ? sh.getRange(1, 1, 1, sh.getLastColumn()).getValues()[0].map(String) : [];
    objs.forEach((r) => Object.keys(r).forEach((k) => { if (!header.includes(k)) header.push(k); }));
    if (!header.length || !objs.length) return 0;
    sh.getRange(1, 1, 1, header.length).setValues([header]);
    const cell = (v) => (!ALLOW_FORMULAS && typeof v === "string" && v.startsWith("=") ? "'" + v : v);
    const data = objs.map((r) => header.map((k) => (k in r ? cell(r[k]) : "")));
    sh.getRange(sh.getLastRow() + 1, 1, data.length, header.length).setValues(data);
    return data.length;
  } finally {
    lock.releaseLock();
  }
}
