---
name: shortkey
description: Use before writing any small, common script (fetch a URL, summarize a CSV, query JSON or SQLite, find/rename files, grep logs, regex extract, backups, simple HTTP API server, CLI skeleton, Flutter screens, ABL batch programs, Google Sheets/Gmail/Drive automation) in Python, JS/TS, Bash, Go, Rust, Java, C#, C/C++, Ruby, PHP, PowerShell, R, Lua, Kotlin, Dart/Flutter, OpenEdge ABL or Google Apps Script. Fills a stored template instead of writing code, to save output tokens.
---

# Shortkey Code: fill templates instead of writing code

Writing code costs output tokens. For common scripts, let the shortkey tools do it.

1. **Find.** Call `shortkey_find` with 2-6 words and the language,
   e.g. `{"task": "csv summary", "lang": "python"}`. Aliases like py, node, ts, pwsh, golang, progress and gs (Apps Script) work.
2. **Run.** If a result fits, call `shortkey_run` with the `id` and **only the vars you change**.
   Defaults cover the rest. Vars marked `*` are required.
   Example: `{"id": "py-csv-summary", "vars": {"path": "sales.csv"}}`
3. **Read only the result.** Do not open or re-print the generated file unless it fails
   or the user asks to see it. If you must change logic, `shortkey_show` it, then edit the file.
4. **No match?** `shortkey_find` then returns the language's universal skeleton (`<prefix>-universal`).
   Run it with only `body` (the core logic; `args` holds the CLI arguments) and optional `imports`/`helpers`.
   - If `shortkey_generate` is set up and the task will come back, generate a real template instead.
   - Otherwise write the code yourself. If the task is likely to come back, save it with
     `shortkey_save` (JSON header with 5-8 tags, a line `---`, then code with `{{var}}` placeholders;
     use `{{var|q}}` for string literals, `"type": "int"` for numbers).
   - Code you write or run often is also learned automatically. Check with `shortkey_learn list`.

Converting or recognizing code
- "Convert this to Go", or "what made this file": call `shortkey_trace` with `path` (or `code`) and `to_lang`,
  then make the call it returns. Or, when you know the template, `shortkey_run` with `to_lang`.
- If a note says that a file you wrote matches a template, use `shortkey_run` for that task from then on.

Rules
- The first use of a learned (`auto-*`) template asks the user for approval. If it says "not run", do not run that code
  another way: tell the user why.
- Learned (`auto-*`) templates and universal skeletons have `VARS:` / `BODY:` comments: change only what they list.
- A run that says a program "is not installed": tell the user, and suggest `python3 scripts/check_runtimes.py`.
- Servers and Flutter apps are only written; tell the user the start command from the result.
- Apps Script (`gas-`) files are only written: pass `cwd` and `out` (e.g. `src/Code.gs`) inside the user's clasp project,
  then tell them to `clasp push` and run the entry function the result names (see docs/apps-script.md).
- Results marked `untested` (Dart, Flutter, ABL, Apps Script): mention that to the user, and check the output.
- Rename templates default to dry runs; ask the user before setting `apply=1`.
- "already exists, nothing was written": pick another `out`. Use `overwrite` only if the user wants that file replaced.
- Pass `cwd` when the user's files are not in the server's working folder.
- Skip shortkey for one-line commands or code that is mostly custom logic: it saves nothing there.
