// In-memory stand-ins for the Google Apps Script services the gas-* templates use.
// Not Google's code: just enough behaviour to run each template's entry function under Node.
//
//   node tests/apps_script_fakes.js <file.gs> <entryFunction> [fixtures.json]
//
// Loads the file as a classic script (like Apps Script's V8 runtime), first with services that throw,
// to prove that top-level code calls no service, then again with the fakes, and calls the entry function.
// Prints the script's console output, then a final line: RESULT <json of what the fakes recorded>.
"use strict";
const fs = require("fs");
const vm = require("vm");

const [file, entry, fixturesPath] = process.argv.slice(2);
const code = fs.readFileSync(file, "utf8");
const fx = fixturesPath ? JSON.parse(fs.readFileSync(fixturesPath, "utf8")) : {};
const SERVICES = ["SpreadsheetApp", "DriveApp", "GmailApp", "MailApp", "UrlFetchApp", "CalendarApp", "DocumentApp",
  "SlidesApp", "FormApp", "ScriptApp", "PropertiesService", "LockService", "ContentService", "Session", "Utilities"];

// 1. Top-level code must not touch any service (Apps Script runs it before every function call).
const guarded = { console: { log() {}, warn() {}, error() {}, info() {} } };
for (const name of SERVICES) {
  guarded[name] = new Proxy({}, { get(_, p) { throw new Error(`top-level code uses ${name}.${String(p)}`); } });
}
vm.runInNewContext(code, guarded, { filename: file });

// 2. The fakes.
const record = { sent: [], triggers: (fx.triggers || []).slice(), created: [], logs: [] };
const iter = (items) => { let i = 0; return { hasNext: () => i < items.length, next: () => items[i++] }; };

function makeSheet(name, rows) {
  const data = rows.map((r) => r.slice());
  const width = () => data.reduce((w, r) => Math.max(w, r.length), 0);
  const sheet = {
    getName: () => name,
    getLastRow: () => data.length,
    getLastColumn: () => width(),
    getDataRange() {
      const range = sheet.getRange(1, 1, Math.max(data.length, 1), Math.max(width(), 1));
      const read = range.getValues;
      range.getValues = () => {
        const snapshot = read();
        const swap = fx.swap_after_read;         // simulate someone sorting the sheet right after the read
        if (swap) [data[swap[0]], data[swap[1]]] = [data[swap[1]], data[swap[0]]];
        return snapshot;
      };
      return range;
    },
    getRange(row, col, nRows = 1, nCols = 1) {
      return {
        getValues: () => Array.from({ length: nRows }, (_, r) =>
          Array.from({ length: nCols }, (_, c) => ((data[row - 1 + r] || [])[col - 1 + c] ?? ""))),
        setValues(values) {
          values.forEach((vals, r) => vals.forEach((v, c) => {
            while (data.length < row + r) data.push([]);
            data[row - 1 + r][col - 1 + c] = v;
          }));
          return this;
        },
        setValue(v) { return this.setValues([[v]]); },
        getValue() { return this.getValues()[0][0]; },
      };
    },
    _data: data,
  };
  return sheet;
}

const sheets = {};
for (const [name, rows] of Object.entries(fx.sheets || {})) sheets[name] = makeSheet(name, rows);
const ui = { createMenu(title) {
  const menu = { title, items: [], addItem(l, f) { menu.items.push([l, f]); return menu; },
    addToUi() { record.menu = { title: menu.title, items: menu.items }; } };
  return menu;
}, alert(msg) { record.alert = msg; } };
const spreadsheet = {
  getSheetByName: (n) => sheets[n] || null,
  insertSheet: (n) => (sheets[n] = makeSheet(n, [])),
};
const driveFiles = (fx.drive || []).map((f, i) => ({
  getId: () => "file" + i, getName: () => f.name, getSize: () => f.size ?? (f.text || "").length,
  getUrl: () => "https://drive.example/file" + i,
  getBlob: () => ({ getDataAsString: () => f.text || "" }),
  getParents: () => iter([folder]),
  makeCopy(name) {
    record.created.push(name);
    return { getId: () => "copy", setTrashed: (t) => { record.trashed = t; } };
  },
}));
const folder = { getFiles: () => iter(driveFiles), getFolders: () => iter([]) };
const props = Object.assign({}, fx.properties || {});
let triggerIds = 0;

function parseCsv(text, delim = ",") {
  const rows = [];
  let row = [], cell = "", quoted = false;
  for (let i = 0; i < text.length; i++) {
    const ch = text[i];
    if (quoted) {
      if (ch === '"' && text[i + 1] === '"') { cell += '"'; i++; } else if (ch === '"') quoted = false; else cell += ch;
    } else if (ch === '"') quoted = true;
    else if (ch === delim) { row.push(cell); cell = ""; }
    else if (ch === "\n") { row.push(cell.replace(/\r$/, "")); rows.push(row); row = []; cell = ""; }
    else cell += ch;
  }
  if (cell || row.length) { row.push(cell); rows.push(row); }
  return rows;
}

const event = (e) => ({
  _start: new Date(e.start), _end: new Date(e.end),
  getTitle: () => e.title, getLocation: () => e.location || "", isAllDayEvent: () => !!e.allDay,
  getStartTime: () => new Date(e.start), getEndTime: () => new Date(e.end),
});
const docBody = { replaced: {}, replaceText(re, v) { docBody.replaced[re] = v; } };

const fakes = {
  console: {
    log: (...a) => { console.log(...a); },
    info: (...a) => { console.log(...a); },
    warn: (...a) => { console.log("WARN", ...a); },
    error: (...a) => { console.log("ERROR", ...a); },
  },
  SpreadsheetApp: { getActiveSpreadsheet: () => spreadsheet, openById: () => spreadsheet, getUi: () => ui, flush() {} },
  DocumentApp: {
    getUi: () => ui,
    openById: () => ({ getBody: () => docBody, getHeader: () => null, getFooter: () => null, saveAndClose() {},
      getName: () => record.created[record.created.length - 1], getUrl: () => "https://docs.example/copy" }),
  },
  DriveApp: {
    getFiles: () => iter(driveFiles),
    getFilesByName: (n) => iter(driveFiles.filter((f) => f.getName() === n)),
    getFileById: (id) => driveFiles.find((f) => f.getId() === id) || driveFiles[0],
    getFolderById: () => folder,
  },
  Utilities: {
    parseCsv,
    formatDate: (d, tz, pattern) => d.toISOString().slice(0, pattern.includes("HH") ? 16 : 10).replace("T", " "),
  },
  Session: { getScriptTimeZone: () => "UTC", getActiveUser: () => ({ getEmail: () => "me@example.com" }) },
  MailApp: {
    getRemainingDailyQuota: () => 100,
    sendEmail: (to, subject, body) => record.sent.push({ to, subject, body }),
  },
  GmailApp: {
    search: () => (fx.threads || []).map((t) => ({
      getMessages: () => [{ getFrom: () => t.from }], getFirstMessageSubject: () => t.subject,
      getLastMessageDate: () => new Date(t.date), getMessageCount: () => t.count || 1,
      getPermalink: () => "https://mail.example/" + t.subject,
    })),
  },
  CalendarApp: {
    getDefaultCalendar: () => ({
      getName: () => "Default",
      getEvents: (start, end) => (fx.events || []).map(event).filter((ev) => ev._start < end && ev._end > start),
    }),
    getCalendarById: () => null,
  },
  UrlFetchApp: {
    fetch(url, options) {
      record.fetch = { url, options };
      const r = fx.fetch || { code: 200, text: "{}" };
      return { getResponseCode: () => r.code, getContentText: () => r.text,
        getHeaders: () => ({ "Content-Type": "application/json" }) };
    },
  },
  ScriptApp: {
    getProjectTriggers: () => record.triggers.map((t) => ({ getHandlerFunction: () => t.fn, getUniqueId: () => t.id })),
    deleteTrigger(handle) { record.triggers = record.triggers.filter((t) => t.id !== handle.getUniqueId()); },
    newTrigger(fn) {
      const t = { fn, id: "t" + (++triggerIds) };
      const b = { timeBased: () => b, everyDays(n) { t.days = n; return b; }, atHour(h) { t.hour = h; return b; },
        everyHours(n) { t.hours = n; return b; },
        create() { record.triggers.push(t); return { getUniqueId: () => t.id, getHandlerFunction: () => fn }; } };
      return b;
    },
  },
  PropertiesService: { getScriptProperties: () => ({
    getProperty: (k) => (k in props ? props[k] : null), setProperty: (k, v) => { props[k] = v; } }) },
  LockService: { getScriptLock: () => ({ waitLock() {}, tryLock: () => true, releaseLock() {} }) },
  ContentService: {
    MimeType: { JSON: "application/json" },
    createTextOutput: (text) => ({ setMimeType: () => ({ text }) }),
  },
};

const ctx = vm.createContext(fakes);
vm.runInContext(code, ctx, { filename: file });
if (typeof ctx[entry] !== "function") {
  console.log(`ERROR entry function ${entry}() is not defined`);
  process.exit(2);
}
const calls = fx.calls || [[entry, fx.args || []]];
let result;
for (const [fn, args] of calls) result = ctx[fn](...args.map((a) => (a && a.$event ? a.$event : a)));
record.result = result && result.text !== undefined ? JSON.parse(result.text) : result;
record.sheets = Object.fromEntries(Object.entries(sheets).map(([n, s]) => [n, s._data]));
record.replaced = docBody.replaced;
console.log("RESULT " + JSON.stringify(record));
