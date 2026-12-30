<img src=".claude-plugin/icon.png" alt="Shortkey Code icon" width="96">

# Shortkey Code

`v0.6.4` · [Changelog](CHANGELOG.md) · [Privacy](PRIVACY.md) · [Local models](docs/local-models.md) · [Google Apps Script](docs/apps-script.md)

**Spend fewer Claude tokens on code that keeps coming back.**

When Claude writes a script, every line costs output tokens, the most expensive kind.
With **Shortkey Code**, Claude sends only a few words (the task and the language), gets back a
**template id and its variable names**, then sends **only the variable values**. The plugin fills
the template, writes the file, runs it, and returns a short, trimmed result.

```
 Without shortkey                         With shortkey
 ───────────────                          ─────────────
 Claude writes 230 tokens of code   →     Claude: shortkey_find {"task":"csv summary","lang":"py"}
 Claude runs it                           server: py-csv-summary | vars: path="data.csv", delimiter=","
 Claude reads full output                 Claude: shortkey_run {"id":"py-csv-summary","vars":{"path":"sales.csv"}}
                                          server: writes + runs the file, returns ≤2000 chars of output
```

Across all 178 templates, Claude writes **74% fewer output tokens per use**, and total token cost is **64% lower**.
Savings range from 44% for short R scripts to 88% for Flutter screens: the longer the boilerplate, the bigger the saving.
See [Benchmarks](#benchmarks) for each language. Run `shortkey_stats` to see your own totals.

- **No setup:** Python 3.9+ standard library only. No `pip install`.
- **178 built-in templates in 20 languages:** Python, JavaScript, TypeScript, Bash, Go, Ruby, PHP, Rust, Java, C#, C, C++, PowerShell, R, Lua, Kotlin, Dart, Flutter, OpenEdge ABL and Google Apps Script. Each language also has a **universal skeleton** for tasks without a template.
- **Trace and convert:** any code traces back to its template and the values filled in. Convert it to another language with one call.
- **Learns by itself:** code that Claude writes or runs again and again becomes a new template automatically (Claude Code). It is stored only on your computer, and you can [turn it off](#auto-learning-claude-code).
- **Smart search:** BM25 ranking with synonyms, stemming and typo tolerance. When nothing fits, you get the language's universal skeleton instead of a wrong guess.
- **Fast:** templates and the search index stay in memory, compiled programs are cached by source hash, and JavaScript/TypeScript run on bun or deno when installed.
- **Works with local models:** Claude Code learns templates; a local model (e.g. Ollama) can reuse the same folder over MCP. Templates carry `VARS:`/`RETURNS:` comments so small models fill in values safely.
- **Optional extras:** a local model can write new templates (validated before saving), and a local embedding model can rerank search results.

---

## Install

Needs Python 3.9 or newer on PATH. On Windows, `python3`, `python` or `py` all work; the plugin starts the first one that runs. Nothing else needs setting up: after the install and a restart it is ready. If Python is missing, Claude Code tells you once. Templates in other languages need that language installed (`python3 scripts/check_runtimes.py` lists them).

### Claude Code (terminal)

Run these in your normal terminal (PowerShell, bash or zsh), then restart Claude Code:

```bash
claude plugin marketplace add Pharase/claude-shortkey
claude plugin install shortkey-code@skc
```

To update later:

```bash
claude plugin marketplace update skc
claude plugin update shortkey-code@skc
```

### Updating from `skc`

The plugin was called `skc` before 0.5.0. Update the marketplace, install it under its new name, then restart Claude Code:

```bash
claude plugin marketplace update skc
claude plugin install shortkey-code@skc
```

If `claude plugin list` still shows `skc@skc`, run `claude plugin uninstall skc@skc`. Your templates and stats in `~/.claude-shortkey/` are kept.
The slash command is now `/shortkey-code:sk`.

### VS Code (Claude Code extension)

Install the **Claude Code** extension, then open this link to go straight to the install dialog:

```text
vscode://anthropic.claude-code/install-plugin?plugin=shortkey-code&marketplace=Pharase/claude-shortkey
```

Or type `/plugin` on its own in the Claude Code panel, add the marketplace `Pharase/claude-shortkey`, and install `shortkey-code`.
Longer commands such as `/plugin install …` do not work in the panel. Reload the window afterwards.

### Claude Desktop

Clone the repo, then add this to `claude_desktop_config.json`
(macOS: `~/Library/Application Support/Claude/`, Windows: `%APPDATA%\Claude\`) and restart the app:

```json
{
  "mcpServers": {
    "shortkey": {
      "command": "python3",
      "args": ["/absolute/path/to/claude-shortkey/server/shortkey.py"]
    }
  }
}
```

### Cursor

Clone the repo, then add the same `mcpServers` block to `~/.cursor/mcp.json` (or `.cursor/mcp.json` in a project).

### VS Code (GitHub Copilot agent mode)

Clone the repo, then add this to `.vscode/mcp.json`:

```json
{
  "servers": {
    "shortkey": {
      "type": "stdio",
      "command": "python3",
      "args": ["/absolute/path/to/claude-shortkey/server/shortkey.py"]
    }
  }
}
```

### Continue (local models)

See [docs/local-models.md](docs/local-models.md).

On Windows, use `"command": "python"` (or `"py"`) if `python3` is not found.

---

## Tools

| Tool | What Claude sends | What comes back |
|---|---|---|
| `shortkey_find` | `task` (2-6 words), `lang` | up to 3 template ids with their vars and defaults, or the language's universal skeleton |
| `shortkey_run` | `id`, `vars` (only the changed ones), optional `to_lang`, `out`, `overwrite`, `cwd`, `run`, `args`, `timeout` | file path, exit code, trimmed stdout/stderr |
| `shortkey_trace` | `code` or `path`, optional `lang`, `to_lang` | the template it came from, its family, the filled-in values, the same task in other languages, and the exact call to convert it |
| `shortkey_show` | `id` | the template code (only when the logic must change) |
| `shortkey_save` | template text | saved to `~/.claude-shortkey/templates/` |
| `shortkey_generate` | `task`, `lang` | a local model writes a new template and saves it |
| `shortkey_learn` | `list`, `forget <id>`, or `promote <fingerprint>` | learned templates and candidates |
| `shortkey_stats` | nothing | runs and estimated tokens saved |

## Languages and templates

Most languages share the same core set, so Claude can switch languages without learning new names:
**http-get, grep-lines, csv-summary, find-files, word-freq, cli-skeleton, http-server, regex-extract, batch-rename**,
plus **json-query**, or **dir-tree** / **file-stats** where the standard library has no JSON parser.
Bash, Go and JavaScript have only the templates listed below; for anything else, Claude gets their universal skeleton.

| Language | Prefix | Runs with | Extras | Tested here |
|---|---|---|---|---|
| Python | `py-` | the Python that runs the plugin | sqlite-query, json-query | ✅ |
| JavaScript | `js-` | `bun`, `deno` or `node` | only fetch-json, grep-lines, http-server | ✅ (all four runtimes) |
| TypeScript | `ts-` | `bun`, `deno`, `tsx` or `npx tsx` | json-query | ✅ (all four runtimes) |
| Bash | `sh-` | `bash` | only backup-dir, find-large | ✅ |
| Go | `go-` | `go run` | only http-get | ✅ |
| Ruby | `rb-` | `ruby` | json-query | ✅ |
| PHP | `php-` | `php` (server: `php -S`) | json-query | ✅ |
| Rust | `rs-` | `rustc` once, then the cached binary | dir-tree, file-stats | ✅ |
| Java | `java-` | `javac` once, then `java -cp` (JDK 17+) | dir-tree | ✅ |
| C# | `cs-` | `dotnet run file.cs` (.NET 10) | json-query | ✅ |
| C | `c-` | `gcc` once, then the cached binary | dir-tree | ✅ |
| C++ | `cpp-` | `g++ -std=c++17` once, then the cached binary | dir-tree | ✅ |
| PowerShell | `ps-` | `pwsh`, or `powershell` if it is missing | json-query | ✅ |
| R | `r-` | `Rscript` | plot-csv, linear-model, group-summary | ✅ |
| Lua | `lua-` | `lua` 5.3+ | ini-parse, csv-sort | ✅ |
| Kotlin | `kt-` | `kotlin file.main.kts` | dir-tree | ✅ |
| Dart | `dart-` | `dart run` | json-query | ✅ (in GitHub CI) |
| Flutter | `flutter-` | `flutter run -t file` (not auto-run) | starter, list-detail, form, login, bottom-nav, http-list, todo, settings/theme, grid-gallery, stopwatch | 🔍 `flutter analyze` in CI |
| OpenEdge ABL | `abl-` | `_progres -b -p file.p` | json-query, csv-to-json, db-report, cli-params | 🔍 `scripts/abl_lint.py` |
| Google Apps Script | `gas-` | `clasp push`, then run in the Apps Script editor (not auto-run) | sheet-summary, sheet-append, gmail-search, mail-merge, calendar-events, doc-from-template, time-trigger, custom-menu | 🧪 run against in-memory fakes |

✅ = every template is run in the test suite: scripts must exit 0 and servers must answer `GET /health`.
🔍 = checked statically but not run: Flutter apps need a device or emulator, and ABL needs a licensed OpenEdge runtime.
🧪 = Apps Script runs only on Google's servers. Each `gas-` template runs under Node against small stand-ins for
SpreadsheetApp, DriveApp, GmailApp and the other services (`tests/test_apps_script.py`); setup with clasp is in
[docs/apps-script.md](docs/apps-script.md).
Flutter templates pass `flutter analyze` in CI with no errors or warnings (they import the classic
`package:flutter/material.dart`; Flutter 3.47+ suggests `package:material_ui/material_ui.dart`, so switch that import if you
are on a newer Flutter). ABL templates pass a structural lint (statements, blocks, strings, include braces, `USING` order).
These and the Apps Script templates are marked `"untested": true`, and search results say so. Please report any problems you find.

**Escaping is tested for every language that has a checker:** each template is filled with hostile values
(quotes, `$`, `#{`, `~`, braces, backslash, é) and must still pass its language's own syntax checker
(`tests/test_escaping.py`).

A missing runtime is never an error: the file is still written, and the result says which program to install.

### Check your machine

```text
$ python3 scripts/check_runtimes.py
language    templates  status                               found     version
python             11  ✓ ok                                 python3   3.13
javascript          4  ✓ ok                                 bun       1.5
...
dart               11  ✗ missing                            -

To enable the missing languages:
  Dart SDK                             brew tap dart-lang/dart && brew install dart
```

It checks all 20 runtimes and their minimum versions (Python 3.9, Java 17, .NET 10, Lua 5.3, PowerShell 7…) and prints
the install command for your platform. `--json` for scripts, `--strict` to fail when something is missing.

## Speed

- **Everything stays in memory.** Templates, their parsed metadata, trace patterns and the search index are loaded once per server process. Changes are noticed with a few `stat` calls, at most every 2 seconds (`SHORTKEY_RELOAD_SECONDS`); nothing is re-read unless a file changed.
- **Compiled programs are cached.** Rust, C, C++ and Java builds are stored in `~/.claude-shortkey/bin_cache/`, keyed by SHA-256 of the source, compiler and flags. A warm run skips the compiler entirely; the cache keeps the 200 most recently used builds (`SHORTKEY_BIN_CACHE_MAX`).
- **Fast JavaScript and TypeScript.** shortkey uses `bun`, then `deno`, then `node` / `tsx`, whichever is installed first. Force one with `SHORTKEY_JS_RUNTIME=node`.
- **A light hook.** The learning hook starts Python with `-S`, recognizes known templates by one lookup in a precomputed fingerprint table, and does about 1-2 ms of work per file.

## Families, trace and conversion

Every template has a **family**: the task it solves, shared across languages.
For example, `py-csv-summary`, `rs-csv-summary` and `abl-csv-summary` are all family `csv-summary`.

**Trace** turns code back into a template. `shortkey_trace` compiles each template into a pattern. Every placeholder becomes a capture for that language's string syntax, and each capture is decoded with that language's escaping rules. So the original values come back exactly, even with `$`, `#{`, quotes, `~`, braces or non-ASCII text:

```text
shortkey_trace {"path": "report.py", "to_lang": "rust"}
→ match: py-csv-summary [python] family csv-summary (exact)
  vars: path="sales.csv", delimiter=","
  same family in: abl, appsscript, c, cpp, csharp, dart, java, kotlin, lua, php, powershell, r, ruby, rust, typescript
  to rust: shortkey_run {"id": "rs-csv-summary", "vars": {"path": "sales.csv", "delimiter": ","}}
```

Code that was edited by hand is still recognized as a close match (`edited`, with a similarity score). Unrelated code returns no match.

**Convert** in one call: `shortkey_run {"id": "py-word-freq", "vars": {"top": 5}, "to_lang": "lua"}` runs `lua-word-freq` with the same values. Values with no counterpart in the target template are listed.

**Universal skeletons.** When the template you need doesn't exist in a language, `shortkey_find`, `shortkey_trace` and `shortkey_run` return that language's `<prefix>-universal` skeleton instead. For example, Go has no sqlite template, so you get `go-universal`. Each skeleton already has the usual imports, read/write helpers, a `main` with error handling and exit codes, and `args`. Claude sends only `body`, the core logic, plus optional `imports` and `helpers`. Multi-line bodies are indented automatically. The result also names a template in another language to port the logic from.

## Auto-learning (Claude Code)

**This is on by default and stays on your computer.** A `PostToolUse` hook runs after each file Claude writes or edits and each Bash or PowerShell command. It stores the code it sees in `~/.claude-shortkey/` and makes no network requests. Claude Code shows you a notice the first time. [PRIVACY.md](PRIVACY.md) lists what is stored, what Claude can see, and how to delete it.

To turn it off, add `"env": { "SHORTKEY_LEARN": "0" }` to `~/.claude/settings.json` and restart Claude Code. On Windows the hook needs Git Bash; without it, nothing is learned and everything else works.

It watches files that Claude **writes, edits or runs**:

1. **Structural fingerprint.** Comments and whitespace are dropped, strings and numbers become placeholders, import lines are sorted, and locally defined names (variables, parameters, functions) are renamed by order of first use. Two scripts that differ only in values or variable names get the same fingerprint; a script that calls a different function does not.
2. **Known template?** One lookup in a precomputed table of all templates' fingerprints. If Claude hand-wrote code that already is a template, nothing new is learned. Claude gets a note with the template and the exact `shortkey_run` call, including the values it used, and `shortkey_stats` counts a missed saving.
3. **Occasions, not keystrokes.** Repeats of the same file within 10 minutes (`SHORTKEY_LEARN_WINDOW`) count once, so one edit-and-run loop is not mistaken for a pattern.
4. **Learning.** At **3 separate occasions** (`SHORTKEY_LEARN_MIN`), and only if the code passes a syntax check, it writes `auto-<name>-<hash>.tpl`:
   - values that changed between occasions become variables;
   - file paths, URLs, command-line flags and port numbers become variables even when they never changed;
   - the same value used in several places becomes one variable;
   - everything else stays exactly as written.
5. **Findable.** Each learned template gets 5–8 tags (from the file name, detected actions like fetch/parse/count, file formats and imported modules) and a description from the first comment or docstring, so a natural search finds it.
6. **Safe for small models.** It starts with a comment block that lists the variables, their types and defaults, and what the program returns.
7. **You approve it first.** The first time Claude wants to use a learned template, you see its full code and Claude Code asks you. Claude cannot answer for you, and a template that changes asks again. In a client that cannot show the question, approve it in a terminal: `python3 server/shortkey.py approve <id>` (`python` or `py` on Windows if `python3` is not found).
8. Each later occasion **updates the template** with new defaults and variables.

Filters: code that looks like it contains secrets is never stored. That covers API keys and tokens (Anthropic, OpenAI, GitHub, GitLab, Slack, Stripe, AWS, Google), JWTs, private keys, `user:password@` URLs, Bearer tokens, `password = "..."` style assignments, and in shell scripts `PASSWORD=...` and `curl -u user:...`. Files under `shortkey_out/`, `node_modules`, `.git`, `venv`, `site-packages`, `target`, `dist`, `build` and `__pycache__` are ignored, as are files under 5 lines or over 20,000 characters. `shortkey_learn forget <id>` deletes a learned template and stops that shape from being learned again; `SHORTKEY_LEARN=0` turns learning off.

## Search

`shortkey_find` uses `server/indexer.py`, an in-memory inverted index:

- **Field-weighted BM25:** matches in `id` count most (3.0), then `tags` (2.5), `desc` (1.5) and variable names (1.0).
- **Stemming and synonyms:** "fetching" matches "fetch", and a query for curl also finds http/request/download templates.
- **Typos:** character trigrams map unknown words to the closest known ones ("sumarize cvs" still finds the CSV summary).
- **Usage boost:** `0.15 × log(1 + runs)`, so templates you use often rank higher.
- **Confidence cutoff:** a result must score at least `SHORTKEY_MIN_SCORE` (2.5) and match at least a third of the query's words. Otherwise the answer is "no template", not a false positive.
- **Language filter:** aliases such as `py`, `node`, `golang`, `zsh`, `pwsh` and `progress` work. If nothing fits in the requested language, related languages are offered (JS↔TS, C↔C++, Java↔Kotlin, Dart↔Flutter), then any language, marked "other language".

Benchmark (`tests/test_search_recall.py`, 38 noisy queries across the whole library): **Recall@1 100%, Recall@3 100%**, and unrelated queries return nothing.

**Optional embedding reranker.** Set `SHORTKEY_EMBED_MODEL` (e.g. `nomic-embed-text` in Ollama). The top results are then reranked by cosine similarity. Template embeddings are cached by SHA-256 in `~/.claude-shortkey/embed_cache.json`, so unchanged templates are never embedded twice.

## Template format

A template is a `.tpl` file: a JSON header, a line with only `---`, then the code.

```text
{
  "id": "py-hello",
  "lang": "python",
  "desc": "Greet someone N times",
  "tags": ["hello", "greet", "print", "console", "name"],
  "vars": {
    "name":  {"default": "world"},
    "times": {"default": 1, "type": "int"}
  }
}
---
for _ in range({{times}}):
    print("hello, " + {{name|q}})
```

| Placeholder | Inserts |
|---|---|
| `{{x}}` | the raw value |
| `{{x\|q}}` | a **string literal for the template's language**, escaped so nothing is interpolated (`$` in PHP/Kotlin/Dart, `#{` in Ruby, single quotes in PowerShell, `~` escapes in ABL) |
| `{{x\|sh}}` | a shell-quoted argument |
| `{{x\|json}}` | a JSON literal (lists, objects, `null`) |
| `{{x\|jsonq}}` | JSON text inside a string literal, for `json.loads(...)` |
| `{{x\|snake}}` `{{x\|camel}}` `{{x\|pascal}}` `{{x\|upper}}` `{{x\|lower}}` | case conversions |

Optional header keys:
- `"autorun": false` for servers and apps
- `"run": [["cmd", "{file}"]]` for a custom run command, which may be several steps and may use `{{var}}`; `{bin}` is the compiled binary
- `"run_args": ["--help"]`
- `"entry": "main"`: the function to run, for languages that are not run as a script (Apps Script)
- `"untested": true`

A var without `"default"` is required. Give templates **5-8 tags** (verbs, nouns, formats) so search can find them; `shortkey_save` reminds you if there are fewer.

Templates load from, in order (later ones override earlier ones with the same id):
1. `templates/` in this repo
2. folders in `SHORTKEY_TEMPLATES` (separated by `:`, or `;` on Windows), e.g. a shared team repo
3. `~/.claude-shortkey/templates/` (saved, generated and learned templates)

## Configuration (environment variables)

| Variable | Default | Meaning |
|---|---|---|
| `SHORTKEY_HOME` | `~/.claude-shortkey` | user templates, stats, learning data |
| `SHORTKEY_TEMPLATES` | none | extra template folders |
| `SHORTKEY_MAX_OUTPUT` | `2000` | max characters of program output returned to Claude |
| `SHORTKEY_TIMEOUT` | `60` | seconds before a run is stopped |
| `SHORTKEY_MIN_SCORE` | `2.5` | search confidence cutoff |
| `SHORTKEY_LEARN` / `SHORTKEY_LEARN_MIN` | `1` / `3` | auto-learning on/off; separate occasions needed |
| `SHORTKEY_DEBUG` | none | set to `1` to see why the hook skipped a file (run `claude --debug`) |
| `SHORTKEY_LEARN_WINDOW` | `600` | seconds in which repeats of the same file count as one occasion |
| `SHORTKEY_TRACE_MIN` | `0.8` | how similar edited code must be for `shortkey_trace` to call it a match |
| `SHORTKEY_RELOAD_SECONDS` | `2` | how often the server checks template folders for changes |
| `SHORTKEY_BIN_CACHE_MAX` | `200` | compiled builds kept in `bin_cache/` |
| `SHORTKEY_JS_RUNTIME` | auto | force `bun`, `deno`, `node` or `tsx` |
| `SHORTKEY_MODEL` | none | local model that writes new templates (`shortkey_generate`) |
| `SHORTKEY_API_URL` | `http://localhost:11434/v1/chat/completions` | OpenAI-compatible endpoint that needs no key (Ollama, LM Studio) |
| `SHORTKEY_EMBED_MODEL` | none | turns on embedding rerank, e.g. `nomic-embed-text` |
| `SHORTKEY_EMBED_URL` | `http://localhost:11434/api/embeddings` | Ollama-style embeddings endpoint |
| `SHORTKEY_EMBED_WEIGHT` | `3.0` | how much the embedding score counts in the ranking |

## Local models (Ollama)

**Free local generation:**

```bash
ollama pull qwen2.5-coder:7b
export SHORTKEY_MODEL=qwen2.5-coder:7b
```

Shortkey Code never reads or sends API keys, so generation works only with a model that needs none.

`shortkey_generate` guards small models:
- temperature 0, and a prompt with a worked example
- validation of the format, declared and used variables, defaults, 5–8 tags and syntax
- one retry with the reason; after a second failure nothing is saved

**Hybrid workflow:** Claude Code teaches (its hook learns templates), and a local model in any MCP client (e.g. Continue with Ollama) reuses the same `~/.claude-shortkey/templates/`. Small models only pick a template and fill in values, and the `VARS:` / `RETURNS:` / `BODY:` comments tell them exactly what they may change.
Setup, a Continue config example and rules for small models: [docs/local-models.md](docs/local-models.md), [rules/shortkey-local.md](rules/shortkey-local.md).

## Benchmarks

`python3 benchmarks/run.py --update-readme` regenerates this table. Full numbers are in [benchmarks/RESULTS.md](benchmarks/RESULTS.md) and `benchmarks/results.json`.

<!-- BENCH:START -->
**v0.2.0 → v0.6.4** (`benchmarks/overhead.py`, medians). Before: measured 2026-12-30 on Linux x86_64, 4 CPUs. After: measured 2026-12-30 on Linux x86_64, 4 CPUs.

| Measure | Before | After | Change |
|---|---|---|---|
| Search (`shortkey_find`) | 0.79 ms | 0.06 ms | 13× faster |
| Fill and write a template | 4.96 ms | 0.52 ms | 10× faster |
| Trace code to its template | 5.447 ms | 0.014 ms | 389× faster |
| Hook work per file (in-process) | 5.92 ms | 0.95 ms | 6× faster |
| Hook end to end (incl. Python start-up) | 58 ms | 31 ms | 2× faster |
| Rust warm run (binary cache) | 229 ms | 2 ms | 114× faster |
| C warm run (binary cache) | 60 ms | 4 ms | 15× faster |
| C++ warm run (binary cache) | 475 ms | 2 ms | 238× faster |
| Java warm run (binary cache) | 447 ms | 71 ms | 6× faster |
| JavaScript warm run (bun when installed) | 26 ms | 6 ms | 4× faster |
| TypeScript warm run (bun when installed) | 104 ms | 6 ms | 17× faster |

Token savings: 73.3% → 74.4% fewer output tokens, 62.4% → 63.8% lower token cost (tool definitions: ~758 → ~782 input tokens).

**All 178 templates: Claude writes 74.4% fewer output tokens; total token cost is 63.8% lower** (5:1 output:input price). Fixed cost: the tool definitions add ~782 input tokens per session.

| Language | Templates | Hand-written code (tokens) | With shortkey: written / read | Output tokens saved | Cost saved | Search top-1 | Search | Trace | Run cold / warm | Runs OK | Universal skeleton saves |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Python | 10 | 191 | 60 / 125 | **68.5%** | 55.4% | 100% | 0.09 ms | 0.03 ms | 0.03 s / 0.02 s | 9/9 | ~190 tokens |
| JavaScript | 3 | 167 | 61 / 115 | **63.7%** | 50.0% | 100% | 0.07 ms | 0.03 ms | 0.01 s / 0.01 s | 2/2 | ~158 tokens |
| TypeScript | 10 | 146 | 61 / 126 | **58.0%** | 40.9% | 90% | 0.1 ms | 0.08 ms | 0.01 s / 0.01 s | 9/9 | ~175 tokens |
| Bash | 2 | 140 | 58 / 94 | **58.4%** | 44.9% | 100% | 0.1 ms | 0.05 ms | 0.02 s / 0.01 s | 2/2 | ~112 tokens |
| Go | 1 | 110 | 60 / 74 | **45.5%** | 32.0% | 100% | 0.05 ms | 0.03 ms | 15.17 s / 0.07 s | 1/1 | ~182 tokens |
| Ruby | 10 | 120 | 60 / 120 | **50.1%** | 30.2% | 90% | 0.09 ms | 0.03 ms | 0.07 s / 0.06 s | 9/9 | ~140 tokens |
| PHP | 10 | 133 | 60 / 118 | **55.0%** | 37.2% | 90% | 0.1 ms | 0.03 ms | 0.04 s / 0.04 s | 9/9 | ~181 tokens |
| Rust | 10 | 274 | 58 / 113 | **78.7%** | 70.4% | 80% | 0.09 ms | 0.03 ms | 0.29 s / 0.0 s | 9/9 | ~208 tokens |
| Java | 10 | 259 | 60 / 114 | **76.9%** | 68.1% | 90% | 0.08 ms | 0.03 ms | 0.72 s / 0.09 s | 9/9 | ~242 tokens |
| C# | 10 | 171 | 60 / 119 | **64.7%** | 50.8% | 90% | 0.12 ms | 0.03 ms | 0.73 s / 0.69 s | 9/9 | ~170 tokens |
| C | 10 | 391 | 59 / 114 | **85.0%** | 79.1% | 80% | 0.09 ms | 0.03 ms | 0.07 s / 0.0 s | 9/9 | ~234 tokens |
| C++ | 10 | 343 | 59 / 114 | **82.7%** | 76.1% | 80% | 0.15 ms | 0.07 ms | 0.75 s / 0.0 s | 9/9 | ~267 tokens |
| PowerShell | 10 | 146 | 61 / 126 | **58.1%** | 40.9% | 90% | 0.09 ms | 0.02 ms | 0.73 s / 0.71 s | 9/9 | ~173 tokens |
| R | 10 | 105 | 59 / 118 | **44.1%** | 21.7% | 90% | 0.12 ms | 0.03 ms | 0.14 s / 0.14 s | 10/10 | ~158 tokens |
| Lua | 10 | 191 | 60 / 102 | **68.8%** | 58.1% | 100% | 0.07 ms | 0.03 ms | 0.0 s / 0.0 s | 10/10 | ~178 tokens |
| Kotlin | 10 | 159 | 60 / 118 | **62.4%** | 47.6% | 90% | 0.08 ms | 0.03 ms | 4.13 s / 1.45 s | 9/9 | ~162 tokens |
| Dart | 10 | 183 | 60 / 122 | **67.0%** | 53.7% | 90% | 0.12 ms | 0.03 ms | 0.25 s / 0.25 s | 9/9 | ~188 tokens |
| Flutter | 10 | 504 | 63 / 163 | **87.5%** | 81.1% | 100% | 0.06 ms | 0.04 ms | – | not run | ~255 tokens |
| OpenEdge ABL | 10 | 347 | 59 / 144 | **82.9%** | 74.6% | 90% | 0.08 ms | 0.03 ms | – | not run | ~124 tokens |
| Google Apps Script | 12 | 356 | 62 / 174 | **82.5%** | 72.7% | 92% | 0.07 ms | 0.03 ms | – | not run | ~625 tokens |

Measured 2026-12-30 on Linux x86_64, 4 CPUs, Python 3.13.18. Token counts ≈ characters ÷ 4. Hand-written = the template's full code. With shortkey = a find call plus a run call that changes 2 values (written), and the find reply plus the run header (read). Program output is the same either way. Cold runs include compiling; warm runs of Rust, C, C++ and Java use the binary cache, and C# and Kotlin cache their own builds. Go's cold run includes compiling its standard library on a new machine. JavaScript and TypeScript use bun when installed. Languages marked "not run" have no run times here; ABL needs a licensed OpenEdge, and the plugin never starts Flutter and Apps Script templates.
<!-- BENCH:END -->

How to read it:
- **Output tokens saved** compares hand-writing the program with the two shortkey calls. It counts the find call, plus a run call that changes 2 values.
- **Cost saved** also counts what Claude reads back: the find reply and the run header. Output tokens are weighted 5× input tokens, as in current Claude pricing.
- **Search top-1** is how often a plain query made from the family name returns that exact template first. Misses are usually a sibling in the same language that also fits.
- **Universal skeleton saves** is the boilerplate Claude doesn't write when no template exists.
- Search, trace and rendering take about a millisecond or less. Running time is dominated by the language's own startup and compile time.

## When it helps, and when it doesn't

- ✅ Repeated, common scripts: data checks, fetches, file chores, scaffolds, and anything you run again and again (auto-learned).
- ✅ Teams: share a template folder, and every repeated task costs a few tokens.
- ❌ One-line commands, or code that is mostly custom logic. Claude still has to write that.
- The eight tool definitions cost about 780 **input** tokens per session. Input tokens are cheaper than output tokens and usually cached, so a few uses per session cover that cost.

## Safety

`shortkey_run` writes and **executes code on your machine** with your user permissions.
Claude Code asks before each MCP tool call unless you allow it. A learned template also needs your approval before its first use, even if you allowed the tool. Review templates from other people before adding them.
Rename templates default to dry runs, and servers and apps are never started automatically. Server templates listen only on your own computer (127.0.0.1).
An existing `out` file is replaced only with `overwrite`, or when it is that template's own output with nothing but values changed.

## Contributing

Add templates in `templates/` (the file name must equal the `id`). See [SOURCES.md](SOURCES.md) for which outside code may be adapted, and how to credit it. Then run:

```bash
python3 -m unittest discover -s tests -v                          # everything
SHORTKEY_LANGS=rust,java python3 -m unittest tests.test_languages  # only some languages
python3 scripts/check_runtimes.py                                 # what can run here
python3 benchmarks/run.py --update-readme                         # refresh the benchmark tables
```

| Test file | Checks |
|---|---|
| `test_shortkey.py` | the MCP protocol and every tool, end to end; the launcher; non-English program output |
| `test_search_recall.py` | search recall on noisy queries; unrelated queries return nothing |
| `test_trace.py` | every template traces back to itself with its exact values; conversion; universal skeletons |
| `test_learn.py` | structural fingerprints, occasions, variables, tags, secret and syntax filters; the hook and its first-run notice; approval of learned templates; programs are taken only from PATH |
| `test_escaping.py` | every template with hostile values passes its language's syntax checker |
| `test_abl_lint.py` | ABL templates pass the structural lint, and the lint catches real mistakes |
| `test_apps_script.py` | every Apps Script template runs under Node against in-memory fakes of Google's services |
| `test_languages.py` | every template whose runtime is installed actually runs (servers answer `/health`) |

The language and escaping tests skip languages whose tools are not installed.

## Privacy

Everything the plugin records stays on your computer. See [PRIVACY.md](PRIVACY.md).

## License

MIT
