# Changelog

## 0.6.4

- **Data loss fixed:** `sh-backup-dir` deleted old backups of other folders with a similar name (`app` also removed `app-data-...`).
- **Server templates listen only on your own computer** (127.0.0.1), not on the whole network. Change the address in the
  written file if other computers or a container must reach it.
- **Learned records:** each one now has its own file, so the hook stays fast as they grow. Existing records are moved over;
  nothing is deleted. A damaged file is set aside as `*.damaged-<time>` instead of being overwritten.
- The same code in files with other names makes one learned template, not several, and `forget` removes all of them.
  Seeing unchanged code again no longer asks for approval again (existing learned templates may ask once more).
- Shell scripts with secrets without quotes (`PASSWORD=...`, `curl -u user:...`) are no longer stored.
- `shortkey_run` does not replace an existing `out` file unless `overwrite` is true or the file is that template's own output.
- A timeout also stops programs started by the program (`go run`, `npx`), so the server no longer hangs on Windows.
- Emoji in values work in Python, Go, Ruby, C, C++ and R templates.
- Usage numbers are right with several Claude windows open.
- Windows: Bash scripts with Thai or other non-Windows text are learned; scripts run with the PowerShell tool are seen;
  written files use Unix line endings; the backup template works when Claude Code was started from Git Bash.
- Tracing a very large file is faster.

## 0.6.3

- Two programs that approve different learned templates at the same moment no longer lose one of the approvals.
- A lock left behind by a crash no longer makes the learning hook miss a record.

## 0.6.2

- **Security, Windows:** programs such as `php` or `bash` are now looked up only in the PATH folders. Before, a program with
  that name in the open project was started instead, so an untrusted project could run its own code.
- Learning also sees scripts run as `python3 "my x.py"`, `./x.py`, `python3.11 x.py` or with a full interpreter path.
- Files saved at the same moment are all recorded.
- Fixed on Windows: programs that print Thai or other non-Windows characters no longer make a run fail.
- If Python is missing, Claude Code tells you once what to install, instead of the plugin failing silently.
- `SHORTKEY_DEBUG=1` shows the hook's messages again.
- Benchmarks: the script works on Windows, the table says where each side was measured, and the note about ABL is corrected.

## 0.6.1

- **You approve learned templates before they run.** The first use shows the full code and asks you, before any file is written, in Claude Code's own
  dialog; Claude cannot answer for you. A template that changes asks again. Templates learned earlier also ask once.
  Clients that cannot ask do not run them until you run `python3 server/shortkey.py approve <id>` in a terminal.

## 0.6.0

- **Auto-learning is built in again and on by default.** It stores code only on your computer and makes no network requests.
  Claude Code shows a notice the first time, before anything is recorded. `SHORTKEY_LEARN=0` turns it off.
  If you added the hook to your own settings for 0.5, remove it there.
- The hook works on Windows without `python3` (it needs Git Bash).
- New: [PRIVACY.md](PRIVACY.md) lists what is stored, what can leave your computer, and how to delete it.
- The plugin is distributed from its GitHub marketplace only.

## 0.5.1

- `server/start.cmd` is stored with Windows line endings, so installed files are identical to the checked ones.

## 0.5.0

- **New name: `shortkey-code`** (was `skc`), because the plugin directory found `skc` too close to another plugin's name.
  The marketplace is still `skc`: `/plugin install shortkey-code@skc`. `renames` entries map both older names to the new one.
  The slash command is now `/shortkey-code:sk`; the tools are still `shortkey_*`, and your data stays in place.
- **No more API keys.** The plugin no longer reads `ANTHROPIC_API_KEY` or `SHORTKEY_API_KEY`, and
  `SHORTKEY_PROVIDER` is gone. `shortkey_generate` works with local models that need no key (Ollama, LM Studio):
  set `SHORTKEY_MODEL`. Existing Ollama setups keep working; generating with the Claude API or another paid API does not.
- Fixed on Windows: the plugin starts without `python3`. `server/start.cmd` tries every `python3`, `python` and `py`
  on PATH and uses the first that is Python 3.9+, so Microsoft Store links and broken installs are skipped.
  macOS and Linux start through `server/start`, which runs `python3` as before.
- Python templates run with the same Python as the plugin.
- Fixed on Windows: `scripts/check_runtimes.py` no longer crashes when its output is piped.

## 0.4.0

- **The plugin no longer installs a hook.** Auto-learning is now optional: to keep it, add the hook to your own
  settings (README, Auto-learning). Templates already learned keep working.
- Fixed on Windows: learned templates and incoming tool calls now always use UTF-8. Learned templates with
  non-ASCII text could not be loaded, and non-English values were garbled.
  To repair an old one, run `shortkey_learn promote <fingerprint>` (`shortkey_learn list` shows the fingerprint).
- Fixed on Windows: Bash templates use the `bash` on PATH (e.g. Git Bash) instead of always starting WSL.
- The core tests also run on Windows in CI.
- Test credentials are now obvious placeholders.
- **Google Apps Script (`gas-`), language 20.** 12 templates plus a universal skeleton: `http-get`
  (UrlFetchApp), `http-server` (web app `doGet`/`doPost`), `csv-summary` (CSV in Drive), `find-files` (Drive),
  `sheet-summary`, `sheet-append`, `gmail-search`, `mail-merge` (dry run by default), `calendar-events`,
  `doc-from-template`, `time-trigger` and `custom-menu`. Aliases: `gs`, `gas`, `apps-script`, `google apps script`,
  `googlescript`, `clasp`.
- Apps Script files are written, not run: the result tells you to `clasp push` and which function to run.
  Setup and the VS Code loop are in `docs/apps-script.md`; a starter clasp folder is in `examples/apps-script/`.
- Template header key `entry`: the function to run, for languages that are not run as a script.
- `tests/test_apps_script.py` runs every `gas-` template under Node against in-memory fakes of Google's services;
  `tests/test_escaping.py` parses Apps Script with Node as a classic script.
- `scripts/check_runtimes.py` checks for clasp. `.gitignore` covers `.clasp.json` and `.clasprc.json`.
- Not yet in the benchmark tables (`python3 benchmarks/run.py --update-readme` adds them).

## 0.3.1

- **New name: SKC (Shortkey Code).** The plugin and marketplace are now `skc`
  (`/plugin install skc@skc`), because Claude Code reserves plugin names that start with `claude-`.
  The marketplace has a `renames` entry from `claude-shortkey` to `skc`, a description, and the plugin
  has a `displayName` and an icon. `claude plugin validate --strict` passes.
- Nothing else changes: the tools are still `shortkey_*`, the environment variables still `SHORTKEY_*`,
  and data stays in `~/.claude-shortkey/`.
- README: VS Code install steps and a one-click install link.

## 0.3.0

Measured numbers are in the README (Benchmarks) and `benchmarks/results.json`; the baseline is
`benchmarks/baseline-0.2.0.json`, measured with the same script on the same machine.

### Speed
- **Binary cache** for Rust, C, C++ and Java: the build is keyed by SHA-256 of the source, compiler and
  flags, stored in `~/.claude-shortkey/bin_cache/` (LRU, `SHORTKEY_BIN_CACHE_MAX`, default 200). Warm runs skip
  the compiler. Java now compiles with `javac` once and runs `java -cp` (main class detected).
- **Fast JS/TS runtimes**: `bun`, then `deno`, then `node` / `tsx` / `npx tsx`. Force one with
  `SHORTKEY_JS_RUNTIME`. All JavaScript and TypeScript templates pass under bun, deno, node and tsx.
- **No disk reads per tool call**: templates, parsed metadata, trace patterns, the search index and usage
  stats stay in memory. Changes are detected with a few `stat` calls at most every `SHORTKEY_RELOAD_SECONDS`
  (default 2). Usage counts update the index in place instead of rebuilding it.

### Learning
- **Structural fingerprint**: comments and whitespace removed, strings and numbers as placeholders, import
  lines sorted (and `import a, b` split), locally defined names renamed by order of first use. Scripts that
  differ only in values or variable names are one pattern; a different API call stays a different pattern.
- **O(1) template match**: a precomputed fingerprint table of all templates (rebuilt only when a template
  folder changes) replaces loading the server in the hook. Hand-written template code gets a nudge with the
  recovered values.
- **Occasions, not sightings**: repeats of the same file within `SHORTKEY_LEARN_WINDOW` (600 s) count once, so
  an edit-and-run loop is not learned as a pattern.
- **Smarter variables**: file paths, URLs, CLI flags and ports become variables even when constant; values
  that changed become variables; the same value in several places is one variable; each variable gets a
  description.
- **Search text**: 5–8 tags from the file name, detected actions (fetch, parse, count…), file formats and
  imported modules, plus a description from the first comment or docstring.
- **Filters**: syntax check before saving (Python compiled, `bash -n`, balanced brackets elsewhere); more
  secret patterns (JWT, `user:password@` URLs, Bearer tokens, Stripe/GitHub/GitLab/Slack/Google keys,
  `password = "..."`-style assignments); `dist/`, `venv/`, `__pycache__/` ignored.
- Hook runs with `python3 -S` (faster start-up).

### Templates
- Portability: `lua-dir-tree`, `lua-batch-rename` no longer use GNU-only `find -printf`; `sh-find-large` no
  longer uses GNU-only `xargs -r`.
- Universal skeletons have `BODY:` / `VARS:` / `RETURNS:` comments listing exactly what is in scope.
- Learned templates start with a `VARS:` / `RETURNS:` comment block.
- Dart templates are verified (GitHub CI runs them and `dart analyze`); Flutter templates pass `flutter analyze`
  with no errors or warnings. They keep `package:flutter/material.dart` for compatibility; Flutter 3.47+ reports it
  as deprecated (info) in favor of `package:material_ui`.

### Validation
- `scripts/check_runtimes.py`: checks all 19 runtimes and their versions, prints install commands.
- `tests/test_escaping.py`: every template filled with hostile values (quotes, `$`, `#{`, `~`, braces,
  backslash, é) passes its language's own syntax checker (116 templates in 13 languages locally).
- `scripts/abl_lint.py` + `tests/test_abl_lint.py`: structural lint for ABL (statements, blocks, strings,
  include braces, `USING` order).
- CI: `dart analyze` and `flutter analyze` on all Dart and Flutter templates (default and hostile values).
- `scripts/render_templates.py`: render a language's templates for external checkers.

### Local models
- `shortkey_generate`: temperature 0, stricter prompt with a worked example, validation (format, declared and
  used vars, defaults, 5–8 tags, syntax) and one retry with the reason; nothing is saved after a second failure.
- `docs/local-models.md`: hybrid workflow (Claude Code teaches, an Ollama model reuses the same templates over
  MCP); `rules/shortkey-local.md`: rules for small models.

## 0.2.0
15 more languages (166 templates), BM25 search, auto-learning, families, trace and cross-language
conversion, universal skeletons, per-language benchmark.

## 0.1.0
First release: MCP server, 16 templates, skill, `/sk` command.
