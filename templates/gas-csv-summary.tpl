{
  "id": "gas-csv-summary",
  "lang": "appsscript",
  "family": "csv-summary",
  "desc": "Apps Script: summarize a CSV file in Google Drive: row count, columns, numeric stats, top text values",
  "tags": ["csv", "summary", "stats", "describe", "drive", "data", "analyze", "columns"],
  "untested": true,
  "entry": "main",
  "vars": {
    "path": {"default": "data.csv", "desc": "file name in Google Drive"},
    "delimiter": {"default": ","}
  }
}
---
// Run main(). Reads the first Drive file with this exact name.
const PATH = {{path|q}};
const DELIM = {{delimiter|q}};

function main() {
  const files = DriveApp.getFilesByName(PATH);
  if (!files.hasNext()) throw new Error("no Drive file named " + PATH);
  const text = files.next().getBlob().getDataAsString("UTF-8").replace(/^\uFEFF/, "");
  const rows = Utilities.parseCsv(text, DELIM);
  const header = rows.shift() || [];
  console.log("rows: " + rows.length);
  console.log("columns (" + header.length + "): " + header.join(", "));
  header.forEach((col, i) => {
    const vals = rows.map((r) => r[i]).filter((v) => v !== undefined && v !== "");
    const nums = vals.map(Number).filter((n) => !isNaN(n));
    if (nums.length && nums.length === vals.length) {
      const sorted = nums.slice().sort((a, b) => a - b);
      const mid = Math.floor(sorted.length / 2);
      const median = sorted.length % 2 ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) / 2;
      const mean = nums.reduce((a, b) => a + b, 0) / nums.length;
      console.log("  " + col + ": numeric n=" + nums.length + " min=" + sorted[0] + " max=" + sorted[sorted.length - 1] +
        " mean=" + mean.toPrecision(4) + " median=" + median);
    } else {
      const counts = new Map();
      vals.forEach((v) => { const k = String(v); counts.set(k, (counts.get(k) || 0) + 1); });
      const top = [...counts.entries()].sort((a, b) => b[1] - a[1]).slice(0, 3);
      console.log("  " + col + ": text n=" + vals.length + " unique=" + counts.size +
        " top=" + JSON.stringify(top));
    }
  });
}
