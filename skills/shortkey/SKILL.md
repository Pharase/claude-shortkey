---
name: shortkey
description: Use before writing any small, common script (fetch a URL, summarize a CSV, query JSON or SQLite, find/rename files, grep logs, regex extract, backups, simple HTTP API server, CLI skeleton) in Python, JavaScript, Bash or Go. Fills a stored template instead of writing code, to save output tokens.
---

# shortkey: fill templates instead of writing code

Writing code costs output tokens. For common scripts, let the shortkey tools do it.

1. **Find.** Call `shortkey_find` with 2-6 words and the language,
   e.g. `{"task": "csv summary", "lang": "python"}`.
2. **Run.** If a result fits, call `shortkey_run` with the `id` and **only the vars you change**.
   Defaults cover the rest. Vars marked `*` are required.
   Example: `{"id": "py-csv-summary", "vars": {"path": "sales.csv"}}`
3. **Read only the result.** Do not open or re-print the generated file unless it fails
   or the user asks to see it. If you must change logic, `shortkey_show` it, then edit the file.
4. **No match?**
   - If `shortkey_generate` is set up, call it once, then `shortkey_run` the new id.
   - Otherwise write the code yourself. If the task is likely to come back, save it with
     `shortkey_save` (JSON header, a line `---`, then code with `{{var}}` placeholders;
     use `{{var|q}}` for quoted strings, `{{var|sh}}` for shell args, `"type": "int"` for numbers).

Rules
- Server templates (`server: not auto-run`) are only written; tell the user the start command.
- Rename and delete style templates default to dry runs; ask the user before setting `apply=1`.
- Pass `cwd` when the user's files are not in the server's working folder.
- Skip shortkey for one-line commands or code that is mostly custom logic: it saves nothing there.
