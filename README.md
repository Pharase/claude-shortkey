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

Measured on the original templates, Claude writes about **84% fewer output tokens per use**.
Run `shortkey_stats` to see your own totals.

- **No setup:** Python 3.9+ standard library only. No `pip install`.
- **166 built-in templates in 19 languages:** Python, JavaScript, TypeScript, Bash, Go, Ruby, PHP, Rust, Java, C#, C, C++, PowerShell, R, Lua, Kotlin, Dart, Flutter and OpenEdge ABL.
- **Learns by itself:** code that Claude writes or runs again and again becomes a new template automatically (Claude Code).
- **Smart search:** BM25 ranking with synonyms, stemming and typo tolerance. When nothing fits, the search answers "no match" instead of a wrong guess.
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
| `shortkey_find` | `task` (2-6 words), `lang` | up to 3 template ids with their vars and defaults, or "no template" |
| `shortkey_run` | `id`, `vars` (only the changed ones), optional `out`, `cwd`, `run`, `args`, `timeout` | file path, exit code, trimmed stdout/stderr |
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

## Auto-learning (Claude Code)

The plugin's `PostToolUse` hook watches files that Claude **writes, edits or runs**:

1. It strips strings and numbers from the code, leaving its shape (a fingerprint).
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

## When it helps, and when it doesn't

- ✅ Repeated, common scripts: data checks, fetches, file chores, scaffolds, and anything you run again and again (auto-learned).
- ✅ Teams: share a template folder, and every repeated task costs a few tokens.
- ❌ One-line commands, or code that is mostly custom logic. Claude still has to write that.
- The seven tool definitions cost about 640 **input** tokens per session. Input tokens are cheaper than output tokens and usually cached, so a few uses per session cover that cost.

## Safety

`shortkey_run` writes and **executes code on your machine** with your user permissions.
Claude Code asks before each MCP tool call unless you allow it. Review templates from other people before adding them.
Rename templates default to dry runs, and servers and apps are never started automatically.

## Contributing

Add templates in `templates/` (the file name must equal the `id`). See [SOURCES.md](SOURCES.md) for which outside code may be adapted, and how to credit it. Then run:

```bash
python3 -m unittest discover -s tests -v                          # everything
SHORTKEY_LANGS=rust,java python3 -m unittest tests.test_languages  # only some languages
```

The language tests run each template whose runtime is installed and skip the rest.

## License

MIT
