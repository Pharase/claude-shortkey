{
  "id": "py-csv-summary",
  "lang": "python",
  "family": "csv-summary",
  "desc": "Summarize a CSV file: row count, columns, numeric stats, top text values",
  "tags": ["csv", "summary", "stats", "describe", "table", "data", "analyze", "columns", "spreadsheet"],
  "vars": {
    "path": {"default": "data.csv"},
    "delimiter": {"default": ","}
  }
}
---
import csv
import statistics
from collections import Counter

PATH = {{path|q}}
DELIM = {{delimiter|q}}

with open(PATH, newline="", encoding="utf-8-sig") as f:
    rows = list(csv.DictReader(f, delimiter=DELIM))

print(f"rows: {len(rows)}")
if rows:
    cols = list(rows[0].keys())
    print(f"columns ({len(cols)}): {', '.join(cols)}")
    for c in cols:
        vals = [r[c] for r in rows if r.get(c) not in ("", None)]
        nums = []
        for v in vals:
            try:
                nums.append(float(v))
            except ValueError:
                pass
        if nums and len(nums) == len(vals):
            print(f"  {c}: numeric n={len(nums)} min={min(nums):g} max={max(nums):g} "
                  f"mean={statistics.fmean(nums):.4g} median={statistics.median(nums):g}")
        else:
            top = Counter(vals).most_common(3)
            print(f"  {c}: text n={len(vals)} unique={len(set(vals))} top={top}")
