{
  "id": "py-sqlite-query",
  "lang": "python",
  "family": "sqlite-query",
  "desc": "SQLite: create table if missing, optionally insert rows, run a query and print a table",
  "tags": ["sqlite", "sql", "database", "db", "query", "table", "insert", "crud", "select"],
  "vars": {
    "db": {"default": "app.db"},
    "table": {"default": "items"},
    "schema": {"default": "id INTEGER PRIMARY KEY, name TEXT, qty INTEGER", "desc": "column definitions"},
    "rows": {"default": [], "desc": "list of lists to insert (match columns after id, or all columns)"},
    "query": {"default": "SELECT * FROM items LIMIT 20"}
  }
}
---
import json
import sqlite3

DB = {{db|q}}
TABLE = {{table|q}}
SCHEMA = {{schema|q}}
ROWS = json.loads({{rows|jsonq}})
QUERY = {{query|q}}

con = sqlite3.connect(DB)
con.execute(f"CREATE TABLE IF NOT EXISTS {TABLE} ({SCHEMA})")
if ROWS:
    cols = [r[1] for r in con.execute(f"PRAGMA table_info({TABLE})")]
    if len(ROWS[0]) == len(cols) - 1:
        cols = cols[1:]  # skip auto id
    ph = ", ".join("?" * len(cols))
    con.executemany(f"INSERT INTO {TABLE} ({', '.join(cols)}) VALUES ({ph})", ROWS)
    con.commit()
    print(f"inserted {len(ROWS)} rows")

cur = con.execute(QUERY)
if cur.description:
    names = [d[0] for d in cur.description]
    data = cur.fetchall()
    widths = [max(len(str(x)) for x in [n] + [r[i] for r in data]) for i, n in enumerate(names)]
    print(" | ".join(n.ljust(w) for n, w in zip(names, widths)))
    print("-+-".join("-" * w for w in widths))
    for r in data:
        print(" | ".join(str(x).ljust(w) for x, w in zip(r, widths)))
    print(f"({len(data)} rows)")
else:
    con.commit()
    print(f"ok, {cur.rowcount} rows affected")
con.close()
