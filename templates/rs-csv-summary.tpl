{
  "id": "rs-csv-summary",
  "lang": "rust",
  "family": "csv-summary",
  "desc": "Rust: summarize a CSV file (rows, columns, numeric min/max/mean)",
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
use std::fs;

fn main() {
    let text = fs::read_to_string({{path|q}}).expect("cannot read file");
    let delim = {{delimiter|q}};
    let mut lines = text.lines().filter(|l| !l.trim().is_empty());
    let header: Vec<&str> = lines.next().unwrap_or("").split(delim).collect();
    let rows: Vec<Vec<&str>> = lines.map(|l| l.split(delim).collect()).collect();
    println!("rows: {}", rows.len());
    println!("columns ({}): {}", header.len(), header.join(", "));
    for (i, col) in header.iter().enumerate() {
        let vals: Vec<&str> = rows.iter().filter_map(|r| r.get(i).copied()).filter(|v| !v.is_empty()).collect();
        let nums: Vec<f64> = vals.iter().filter_map(|v| v.trim().parse().ok()).collect();
        if !vals.is_empty() && nums.len() == vals.len() {
            let min = nums.iter().cloned().fold(f64::INFINITY, f64::min);
            let max = nums.iter().cloned().fold(f64::NEG_INFINITY, f64::max);
            println!("  {}: numeric min={} max={} mean={:.3}", col, min, max, nums.iter().sum::<f64>() / nums.len() as f64);
        } else {
            let mut u = vals.clone();
            u.sort();
            u.dedup();
            println!("  {}: text unique={}", col, u.len());
        }
    }
}
