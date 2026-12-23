{
  "id": "gas-custom-menu",
  "lang": "appsscript",
  "desc": "Apps Script: add a custom menu to Google Sheets (or Docs, Slides, Forms) on open, wired to your functions",
  "tags": ["menu", "ui", "onopen", "sheets", "docs", "button", "addon", "toolbar"],
  "untested": true,
  "entry": "onOpen",
  "vars": {
    "app": {"default": "SpreadsheetApp", "desc": "SpreadsheetApp, DocumentApp, SlidesApp or FormApp"},
    "menu_title": {"default": "Tools"},
    "items": {"default": [["Say hello", "sayHello"]], "desc": "list of [label, function name]"}
  }
}
---
// Bound script: the menu appears when the file is opened (reload the file after pushing).
const APP = {{app|q}};
const MENU_TITLE = {{menu_title|q}};
const ITEMS = {{items|json}};

function onOpen() {
  const menu = ui_().createMenu(MENU_TITLE);
  ITEMS.forEach(([label, fn]) => menu.addItem(label, fn));
  menu.addToUi();
}

function sayHello() {
  ui_().alert("Hello, " + Session.getActiveUser().getEmail());
}

function ui_() {
  if (!["SpreadsheetApp", "DocumentApp", "SlidesApp", "FormApp"].includes(APP)) throw new Error("unknown app " + APP);
  return globalThis[APP].getUi();
}
