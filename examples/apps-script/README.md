# Apps Script starter (clasp)

A folder layout for writing Google Apps Script in VS Code and pushing it with
[clasp](https://github.com/google/clasp). Copy this folder, then follow
[docs/apps-script.md](../../docs/apps-script.md).

| File | What it is |
|---|---|
| `src/appsscript.json` | the project manifest (time zone, V8 runtime, web app settings). clasp needs it in `rootDir`. |
| `.clasp.json.example` | rename to `.clasp.json` and put your script ID in it (or let `clasp create` / `clasp clone` write it) |
| `.claspignore` | files clasp should not push |
| `jsconfig.json` | optional: Apps Script autocomplete in VS Code after `npm i -D @types/google-apps-script` |
| `src/` | your `.gs` files: shortkey writes templates here with `out: "src/<Name>.gs"` |

`jsconfig.json` names the `google-apps-script` types, so VS Code reports them missing until you install them, or delete the file.
