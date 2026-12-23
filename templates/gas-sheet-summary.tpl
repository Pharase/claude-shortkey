{
  "id": "gas-sheet-summary",
  "lang": "appsscript",
  "desc": "Apps Script: summarize a Google Sheets tab: rows, columns, numeric stats, top text values",
  "tags": ["sheets", "spreadsheet", "summary", "stats", "describe", "columns", "table", "google"],
  "untested": true,
  "entry": "main",
  "vars": {
    "spreadsheet_id": {"default": "", "desc": "empty = the spreadsheet this script is bound to"},
    "sheet": {"default": "Sheet1", "desc": "tab name; the first row is the header"}
  }
}
---
// Run main(). Dates count as text; blank cells are skipped.
const SPREADSHEET_ID = {{spreadsheet_id|q}};
const SHEET = {{sheet|q}};

function main() {
  const ss = SPREADSHEET_ID ? SpreadsheetApp.openById(SPREADSHEET_ID) : SpreadsheetApp.getActiveSpreadsheet();
  const sh = ss && ss.getSheetByName(SHEET);
  if (!sh) throw new Error("no sheet named " + SHEET);
  const values = sh.getDataRange().getValues();
  const header = (values.shift() || []).map(String);
  console.log("rows: " + values.length);
  console.log("columns (" + header.length + "): " + header.join(", "));
  header.forEach((col, i) => {
    const vals = values.map((r) => r[i]).filter((v) => v !== "" && v !== null);
    const nums = vals.filter((v) => typeof v === "number");
    if (nums.length && nums.length === vals.length) {
      const sorted = nums.slice().sort((a, b) => a - b);
      const mean = nums.reduce((a, b) => a + b, 0) / nums.length;
      console.log("  " + col + ": numeric n=" + nums.length + " min=" + sorted[0] + " max=" + sorted[sorted.length - 1] +
        " mean=" + mean.toPrecision(4) + " sum=" + nums.reduce((a, b) => a + b, 0));
    } else {
      const counts = {};
      vals.forEach((v) => { const k = String(v); counts[k] = (counts[k] || 0) + 1; });
      const top = Object.entries(counts).sort((a, b) => b[1] - a[1]).slice(0, 3);
      console.log("  " + col + ": text n=" + vals.length + " unique=" + Object.keys(counts).length +
        " top=" + JSON.stringify(top));
    }
  });
}
