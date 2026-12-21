{
  "id": "ts-csv-summary",
  "lang": "typescript",
  "family": "csv-summary",
  "desc": "TypeScript: summarize a CSV file (rows, columns, numeric min/max/mean)",
  "tags": [
    "csv",
    "summary",
    "stats",
    "describe",
    "table",
    "data",
    "columns",
    "analyze"
  ],
  "vars": {
    "path": {
      "default": "data.csv"
    },
    "delimiter": {
      "default": ","
    }
  }
}
---
import { readFileSync } from "node:fs";
const [header, ...rows] = readFileSync({{path|q}}, "utf8").trim().split(/\r?\n/).map((l) => l.split({{delimiter|q}}));
console.log(`rows: ${rows.length}\ncolumns (${header.length}): ${header.join(", ")}`);
header.forEach((col, i) => {
  const vals = rows.map((r) => r[i] ?? "").filter((v) => v !== "");
  const nums = vals.map(Number);
  if (vals.length && nums.every((n) => !Number.isNaN(n))) {
    const mean = nums.reduce((a, b) => a + b, 0) / nums.length;
    console.log(`  ${col}: numeric min=${Math.min(...nums)} max=${Math.max(...nums)} mean=${mean.toFixed(3)}`);
  } else console.log(`  ${col}: text unique=${new Set(vals).size}`);
});
