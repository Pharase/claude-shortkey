# claude-shortkey

**Spend fewer Claude tokens on code that keeps coming back.**

When Claude writes a script, every line costs output tokens, the most expensive kind.
With **claude-shortkey**, Claude sends only a few words (the task and the language), gets back a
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

Across all 166 templates, Claude writes **73% fewer output tokens per use**, and total token cost is **62% lower**.
Savings range from 39% for short Bash scripts to 88% for Flutter screens: the longer the boilerplate, the bigger the saving.
See [Benchmarks](#benchmarks) for each language. Run `shortkey_stats` to see your own totals.

- **No setup:** Python 3.9+ standard library only. No `pip install`.
- **166 built-in templates in 19 languages:** Python, JavaScript, TypeScript, Bash, Go, Ruby, PHP, Rust, Java, C#, C, C++, PowerShell, R, Lua, Kotlin, Dart, Flutter and OpenEdge ABL. Each language also has a **universal skeleton** for tasks without a template.
- **Trace and convert:** any code traces back to its template and the values filled in. Convert it to another language with one call.
- **Learns by itself:** code that Claude writes or runs again and again becomes a new template automatically (Claude Code).
- **Smart search:** BM25 ranking with synonyms, stemming and typo tolerance. When nothing fits, you get the language's universal skeleton instead of a wrong guess.
- **Optional extras:** a cheap or local model can write new templates, and a local embedding model can rerank search results.

---

## Install

### Claude Code (plugin)

```text
/plugin marketplace add Pharase/claude-shortkey
/plugin install claude-shortkey@claude-shortkey
```

Restart Claude Code. You get:
- the MCP tools `shortkey_*`
- a **skill** that tells Claude to look for a template before writing common scripts
- the slash command **`/sk <task> [in <language>]`**, e.g. `/sk summarize sales.csv in python`
- a **hook** that learns templates from code Claude writes or runs often

### Claude Desktop or any other MCP client

Clone the repo and add the server to the client's MCP config (for Claude Desktop: `claude_desktop_config.json`):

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

On Windows, use `"command": "python"` (or `"py"`) if `python3` is not on PATH.
Auto-learning needs Claude Code hooks. In other clients, Claude can still save templates with `shortkey_save`.

---

## Tools

| Tool | What Claude sends | What comes back |
|---|---|---|
| `shortkey_find` | `task` (2-6 words), `lang` | up to 3 template ids with their vars and defaults, or the language's universal skeleton |
| `shortkey_run` | `id`, `vars` (only the changed ones), optional `to_lang`, `out`, `cwd`, `run`, `args`, `timeout` | file path, exit code, trimmed stdout/stderr |
| `shortkey_trace` | `code` or `path`, optional `lang`, `to_lang` | the template it came from, its family, the filled-in values, the same task in other languages, and the exact call to convert it |
| `shortkey_show` | `id` | the template code (only when the logic must change) |
| `shortkey_save` | template text | saved to `~/.claude-shortkey/templates/` |
| `shortkey_generate` | `task`, `lang` | a cheap or local model writes a new template and saves it |
| `shortkey_learn` | `list`, `forget <id>`, or `promote <fingerprint>` | learned templates and candidates |
| `shortkey_stats` | nothing | runs and estimated tokens saved |

## Languages and templates

Every general-purpose language has the same core set, so Claude can switch languages without learning new names:
**http-get, grep-lines, csv-summary, find-files, word-freq, cli-skeleton, http-server, regex-extract, batch-rename**,
plus **json-query**, or **dir-tree** / **file-stats** where the standard library has no JSON parser.

| Language | Prefix | Runs with | Extras | Tested here |
|---|---|---|---|---|
| Python | `py-` | `python3` | sqlite-query, json-query | ✅ |
| JavaScript (Node) | `js-` | `node` | | ✅ |
| TypeScript | `ts-` | `tsx` (or `npx tsx`) | json-query | ✅ |
| Bash | `sh-` | `bash` | backup-dir, find-large | ✅ |
| Go | `go-` | `go run` | | ✅ |
| Ruby | `rb-` | `ruby` | json-query | ✅ |
| PHP | `php-` | `php` (server: `php -S`) | json-query | ✅ |
| Rust | `rs-` | `rustc` then the binary | dir-tree, file-stats | ✅ |
| Java | `java-` | `java File.java` (JDK 17+) | dir-tree | ✅ |
| C# | `cs-` | `dotnet run file.cs` (.NET 10) | json-query | ✅ |
| C | `c-` | `gcc` then the binary | dir-tree | ✅ |
| C++ | `cpp-` | `g++ -std=c++17` then the binary | dir-tree | ✅ |
| PowerShell | `ps-` | `pwsh` | json-query | ✅ |
| R | `r-` | `Rscript` | plot-csv, linear-model, group-summary | ✅ |
| Lua | `lua-` | `lua` 5.3+ | ini-parse, csv-sort | ✅ |
| Kotlin | `kt-` | `kotlin file.main.kts` | dir-tree | ✅ |
| Dart | `dart-` | `dart run` | json-query | ⚠️ review (runs in CI) |
| Flutter | `flutter-` | `flutter run -t file` (not auto-run) | starter, list-detail, form, login, bottom-nav, http-list, todo, settings/theme, grid-gallery, stopwatch | ⚠️ review |
| OpenEdge ABL | `abl-` | `_progres -b -p file.p` | json-query, csv-to-json, db-report, cli-params | ⚠️ review |

✅ = every template is run in the test suite: scripts must exit 0 and servers must answer `GET /health`.
⚠️ = written against the official docs, but not run in the build environment (the Dart SDK download was blocked there, and ABL needs a licensed OpenEdge runtime).
These templates are marked `"untested": true`, and search results say so. The GitHub CI installs Dart and runs the Dart templates. Please report any problems you find.

A missing runtime is never an error: the file is still written, and the result says which program to install.

## Families, trace and conversion

Every template has a **family**: the task it solves, shared across languages.
For example, `py-csv-summary`, `rs-csv-summary` and `abl-csv-summary` are all family `csv-summary`.

**Trace** turns code back into a template. `shortkey_trace` compiles each template into a pattern. Every placeholder becomes a capture for that language's string syntax, and each capture is decoded with that language's escaping rules. So the original values come back exactly, even with `$`, `#{`, quotes, `~`, braces or non-ASCII text:

```text
shortkey_trace {"path": "report.py", "to_lang": "rust"}
→ match: py-csv-summary [python] family csv-summary (exact)
  vars: path="sales.csv", delimiter=","
  same family in: abl, c, cpp, csharp, dart, java, kotlin, lua, php, powershell, r, ruby, rust, typescript
  to rust: shortkey_run {"id": "rs-csv-summary", "vars": {"path": "sales.csv", "delimiter": ","}}
```

Code that was edited by hand is still recognized as a close match (`edited`, with a similarity score). Unrelated code returns no match.

**Convert** in one call: `shortkey_run {"id": "py-word-freq", "vars": {"top": 5}, "to_lang": "lua"}` runs `lua-word-freq` with the same values. Values with no counterpart in the target template are listed.

**Universal skeletons.** When the template you need doesn't exist in a language, `shortkey_find`, `shortkey_trace` and `shortkey_run` return that language's `<prefix>-universal` skeleton instead. For example, Go has no sqlite template, so you get `go-universal`. Each skeleton already has the usual imports, read/write helpers, a `main` with error handling and exit codes, and `args`. Claude sends only `body`, the core logic, plus optional `imports` and `helpers`. Multi-line bodies are indented automatically. The result also names a template in another language to port the logic from.

## Auto-learning (Claude Code)

The plugin's `PostToolUse` hook watches files that Claude **writes, edits or runs**:

0. It first **traces** the code. If Claude hand-wrote code that already matches a template, nothing new is learned. Instead, Claude gets a note naming the template and the exact `shortkey_run` call for next time, and `shortkey_stats` counts it as a missed saving.
1. Otherwise it strips strings and numbers from the code, leaving its shape (a fingerprint).
2. When the same shape appears **3 times** (`SHORTKEY_LEARN_MIN`), it writes `auto-<name>-<hash>.tpl`.
3. Values that changed between runs become **variables**. Paths and URLs also become variables. Values that never changed stay as written.
4. Each later sighting **updates the template**, refreshing its defaults and variables.

Safety:
- Files that look like they contain secrets are never stored. That covers API keys, tokens, private keys, and values assigned to names like `password` or `token`.
- Generated files in `shortkey_out/`, plus `node_modules`, `.git` and virtualenv folders, are ignored.
- `shortkey_learn forget <id>` deletes a learned template and stops that shape from being learned again.
- Set `SHORTKEY_LEARN=0` to turn learning off.

## Search

`shortkey_find` uses `server/indexer.py`, an in-memory inverted index:

- **Field-weighted BM25:** matches in `id` count most (3.0), then `tags` (2.5), `desc` (1.5) and variable names (1.0).
- **Stemming and synonyms:** "fetching" matches "fetch", and a query for curl also finds http/request/download templates.
- **Typos:** character trigrams map unknown words to the closest known ones ("sumarize cvs" still finds the CSV summary).
- **Usage boost:** `0.15 × log(1 + runs)`, so templates you use often rank higher.
- **Confidence cutoff:** a result must score at least `SHORTKEY_MIN_SCORE` (2.5) and match at least a third of the query's words. Otherwise the answer is "no template", not a false positive.
- **Language filter:** aliases such as `py`, `node`, `golang`, `zsh`, `pwsh` and `progress` work. If nothing fits in the requested language, related languages are offered (JS↔TS, C↔C++, Java↔Kotlin, Dart↔Flutter), then any language, marked "other language".

Benchmark (`tests/test_search_recall.py`, 34 noisy queries across the whole library): **Recall@1 100%, Recall@3 100%**, and unrelated queries return nothing.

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
| `SHORTKEY_LEARN` / `SHORTKEY_LEARN_MIN` | `1` / `3` | auto-learning on/off; sightings needed |
| `SHORTKEY_PROVIDER` | `anthropic` | `anthropic` or `openai` (any OpenAI-compatible API) for `shortkey_generate` |
| `SHORTKEY_MODEL` | `claude-haiku-5-5` | model that writes new templates |
| `SHORTKEY_API_URL` | provider default | e.g. `http://localhost:11434/v1/chat/completions` |
| `ANTHROPIC_API_KEY` / `SHORTKEY_API_KEY` | none | key for the generation model |
| `SHORTKEY_EMBED_MODEL` | none | turns on embedding rerank, e.g. `nomic-embed-text` |
| `SHORTKEY_EMBED_URL` | `http://localhost:11434/api/embeddings` | Ollama-style embeddings endpoint |

**Free local generation with Ollama:**

```bash
ollama pull qwen2.5-coder:7b
export SHORTKEY_PROVIDER=openai SHORTKEY_MODEL=qwen2.5-coder:7b
```

## Benchmarks

`python3 benchmarks/run.py --update-readme` regenerates this table. Full numbers are in [benchmarks/RESULTS.md](benchmarks/RESULTS.md) and `benchmarks/results.json`.

<!-- BENCH:START -->
**All 166 templates: Claude writes 73.3% fewer output tokens; total token cost is 62.4% lower** (5:1 output:input price). Fixed cost: the tool definitions add ~758 input tokens per session.

| Language | Templates | Hand-written code (tokens) | With shortkey: written / read | Output tokens saved | Cost saved | Search top-1 | Search | Trace | Run cold / warm | Runs OK | Universal skeleton saves |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Python | 10 | 191 | 60 / 125 | **68.5%** | 55.4% | 100% | 1.72 ms | 0.09 ms | 0.04 s / 0.04 s | 9/9 | ~112 tokens |
| JavaScript | 3 | 166 | 61 / 115 | **63.5%** | 49.7% | 100% | 1.09 ms | 0.05 ms | 0.08 s / 0.07 s | 2/2 | ~83 tokens |
| TypeScript | 10 | 146 | 61 / 126 | **57.9%** | 40.7% | 90% | 1.22 ms | 0.05 ms | 0.23 s / 0.17 s | 9/9 | ~100 tokens |
| Bash | 2 | 96 | 58 / 94 | **39.3%** | 19.6% | 100% | 1.17 ms | 0.04 ms | 0.02 s / 0.02 s | 2/2 | ~39 tokens |
| Go | 1 | 110 | 60 / 74 | **45.5%** | 32.0% | 100% | 0.78 ms | 0.06 ms | 0.76 s / 0.13 s | 1/1 | ~102 tokens |
| Ruby | 10 | 120 | 60 / 120 | **50.0%** | 30.0% | 90% | 1.16 ms | 0.03 ms | 0.09 s / 0.09 s | 9/9 | ~65 tokens |
| PHP | 10 | 133 | 60 / 118 | **55.0%** | 37.2% | 90% | 1.21 ms | 0.04 ms | 0.04 s / 0.04 s | 9/9 | ~103 tokens |
| Rust | 10 | 274 | 58 / 113 | **78.7%** | 70.4% | 80% | 0.86 ms | 0.06 ms | 0.41 s / 0.47 s | 9/9 | ~128 tokens |
| Java | 10 | 258 | 60 / 114 | **76.9%** | 68.1% | 90% | 1.17 ms | 0.05 ms | 0.84 s / 0.88 s | 9/9 | ~160 tokens |
| C# | 10 | 169 | 60 / 119 | **64.4%** | 50.3% | 90% | 0.76 ms | 0.03 ms | 0.53 s / 0.43 s | 9/9 | ~93 tokens |
| C | 10 | 391 | 59 / 114 | **85.0%** | 79.1% | 80% | 0.6 ms | 0.03 ms | 0.09 s / 0.09 s | 9/9 | ~150 tokens |
| C++ | 10 | 343 | 59 / 114 | **82.7%** | 76.0% | 80% | 0.78 ms | 0.03 ms | 1.08 s / 0.98 s | 9/9 | ~184 tokens |
| PowerShell | 10 | 145 | 61 / 126 | **57.7%** | 40.3% | 90% | 1.19 ms | 0.06 ms | 0.53 s / 0.52 s | 9/9 | ~98 tokens |
| R | 10 | 105 | 59 / 118 | **44.1%** | 21.7% | 90% | 0.66 ms | 0.02 ms | 0.2 s / 0.21 s | 10/10 | ~83 tokens |
| Lua | 10 | 180 | 60 / 102 | **66.8%** | 55.5% | 100% | 0.7 ms | 0.04 ms | 0.01 s / 0.01 s | 10/10 | ~104 tokens |
| Kotlin | 10 | 158 | 60 / 118 | **62.3%** | 47.4% | 90% | 1.19 ms | 0.07 ms | 5.24 s / 1.46 s | 9/9 | ~87 tokens |
| Dart | 10 | 184 | 60 / 143 | **67.1%** | 51.5% | 90% | 1.08 ms | 0.04 ms | – | not run | ~110 tokens |
| Flutter | 10 | 504 | 63 / 163 | **87.6%** | 81.1% | 100% | 1.0 ms | 0.06 ms | – | not run | ~177 tokens |
| OpenEdge ABL | 10 | 347 | 59 / 144 | **82.9%** | 74.6% | 90% | 1.12 ms | 0.06 ms | – | not run | ~43 tokens |

Measured 2026-12-21 on Linux x86_64, 2 CPUs, Python 3.13.18. Token counts ≈ characters ÷ 4. Hand-written = the template's full code. With shortkey = a find call plus a run call that changes 2 values (written), and the find reply plus the run header (read). Program output is the same either way. Run times include compiling: Rust, C, C++ and Java compile on every run; C# and Kotlin cache their builds, so warm runs are faster. Dart, Flutter and ABL were not run (no runtime in the build environment).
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
- The eight tool definitions cost about 760 **input** tokens per session. Input tokens are cheaper than output tokens and usually cached, so a few uses per session cover that cost.

## Safety

`shortkey_run` writes and **executes code on your machine** with your user permissions.
Claude Code asks before each MCP tool call unless you allow it. Review templates from other people before adding them.
Rename templates default to dry runs, and servers and apps are never started automatically.

## Contributing

Add templates in `templates/` (the file name must equal the `id`). See [SOURCES.md](SOURCES.md) for which outside code may be adapted, and how to credit it. Then run:

```bash
python3 -m unittest discover -s tests -v                          # everything (core, search, trace, learning, languages)
SHORTKEY_LANGS=rust,java python3 -m unittest tests.test_languages  # only some languages
```

The language tests run each template whose runtime is installed and skip the rest.

## License

MIT
