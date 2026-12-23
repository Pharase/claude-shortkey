# Google Apps Script (`gas-` templates)

Apps Script runs on Google's servers, not on your machine. So shortkey **writes** a `gas-*` template into a
`.gs` file, and you push it to your script project with [clasp](https://github.com/google/clasp), Google's
Apps Script CLI. The file is never run locally.

## Templates

| Id | Entry function | What it does |
|---|---|---|
| `gas-universal` | `main` | skeleton with sheet/row helpers and error logging; send only `body` |
| `gas-http-get` | `main` | `UrlFetchApp` GET/POST JSON, logs status and pretty body |
| `gas-http-server` | `doGet` / `doPost` | web app JSON API with `?path=health` and a small stored list |
| `gas-csv-summary` | `main` | summarize a CSV file stored in Google Drive |
| `gas-find-files` | `main` | find Drive files by name pattern and size, largest first |
| `gas-sheet-summary` | `main` | summarize a Google Sheets tab: numeric stats, top text values |
| `gas-sheet-append` | `main` (or `appendRows_(rows)`) | append objects as rows, adding header columns as needed |
| `gas-gmail-search` | `main` | Gmail search: date, sender, subject (read-only) |
| `gas-mail-merge` | `main` | one email per sheet row with `{column}` placeholders; **dry run by default** |
| `gas-calendar-events` | `main` | upcoming Google Calendar events for the next N days (read-only) |
| `gas-doc-from-template` | `main` | copy a Google Doc and fill its `{placeholders}` |
| `gas-time-trigger` | `installTrigger` | run a function every N hours or daily; `removeTriggers()` stops it |
| `gas-custom-menu` | `onOpen` | custom menu in Sheets, Docs, Slides or Forms |

`gas-http-get`, `gas-http-server`, `gas-csv-summary` and `gas-find-files` share families with the other
languages, so `shortkey_trace` and `to_lang` convert between them (for example `py-csv-summary` ↔ `gas-csv-summary`).

Top-level code holds only constants: Apps Script runs it before every function call, so every service call is
inside a function. IDs and keys don't belong in code; keep them in script properties
(`gas-universal` has `prop_(key, fallback)`).

## One-time setup

1. Install Node.js, then clasp, and log in to your Google account:
   ```bash
   npm install -g @google/clasp
   clasp login
   ```
2. Turn on the Apps Script API for your account at <https://script.google.com/home/usersettings> (clasp needs it).
3. Make a project folder from [examples/apps-script](../examples/apps-script). Set `timeZone` in `src/appsscript.json`
   to yours (for example `Asia/Bangkok`).
4. Connect the folder to a script:
   - a new one: `clasp create --type sheets --title "My script" --rootDir src`
     (`--type standalone`, `docs`, `slides`, `forms` or `webapp` also work)
   - an existing one: `clasp clone <scriptId> --rootDir src` (the ID is in the editor under Project settings)

   Both write `.clasp.json`, and may replace `src/appsscript.json` with the new project's manifest: check `timeZone` again.
   `.clasp.json` holds only the script ID, but it is yours, so it is in `.gitignore`
   (`.clasp.json.example` shows the format). Never commit `~/.clasprc.json`: it holds your login.

## Everyday loop in VS Code

```text
shortkey_run {"id": "gas-sheet-summary", "vars": {"sheet": "Sales"},
              "cwd": "/path/to/my-script", "out": "src/SheetSummary.gs"}
```

```bash
clasp push            # or: clasp push --watch while you edit
clasp open-script     # opens the editor: pick the entry function and press Run
clasp pull            # bring back edits made in the online editor
```

The first run of a function asks you to allow the Google services it uses. Logs appear in the editor's
Execution log and under Executions.

All files in a project share one global scope, so two templates that define the same function name
(most use `main`) can't sit side by side. Rename the function when you keep several, or use
`gas-universal` and put the logic in `body`.

Web apps (`gas-http-server`): Deploy > New deployment > Web app in the editor, or `clasp deploy`. The manifest in
the starter runs the app as you and allows only you to call it; change `webapp.access` to widen it.

## Permissions (`oauthScopes`)

Apps Script works out the scopes from the code. To pin them, add `oauthScopes` to `appsscript.json`, for example:

```json
"oauthScopes": [
  "https://www.googleapis.com/auth/spreadsheets.currentonly",
  "https://www.googleapis.com/auth/script.external_request"
]
```

Once the list is there, a call that needs a scope that is not listed fails, so add each one the templates use.

## How the templates are tested

`tests/test_apps_script.py` runs every `gas-*` template under Node against small in-memory stand-ins for
SpreadsheetApp, DriveApp, GmailApp, MailApp, CalendarApp, UrlFetchApp and the rest
(`tests/apps_script_fakes.js`). It checks that each file parses as a classic script, that top-level code calls no
service, that the entry function exists, and what it does with sample data. `tests/test_escaping.py` parses
every template filled with hostile values. Nothing here runs on Google's servers, so the templates are marked
`"untested"` and search results say so. Please report anything that behaves differently in Apps Script.
