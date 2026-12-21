# claude-shortkey

**Spend fewer Claude tokens on repeated boilerplate code.**

When Claude writes a script, every line it writes costs output tokens, which are the most expensive kind.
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

Measured on the built-in library, Claude writes about **84% fewer output tokens per use**
(about 141 tokens saved on average, up to about 290 for server templates). Run `shortkey_stats` to see your own totals.

- **No setup:** one Python file, standard library only (Python 3.9+). No `pip install`.
- **16 built-in templates** for Python, JavaScript (Node), Bash and Go.
- **Learns:** Claude can save code it wrote as a new template (`shortkey_save`), so the next time costs only a few tokens.
- **Optional model generation:** a cheap model (Claude Haiku) or a **free local model** (Ollama, LM Studio) can write new templates when none match.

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

### Claude Desktop or any other MCP client

Clone the repo and add the server to the client's MCP config (for Claude Desktop, that is `claude_desktop_config.json`):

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

---

## Tools

| Tool | What Claude sends | What comes back |
|---|---|---|
| `shortkey_find` | `task` (2-6 words), `lang` | up to 3 template ids with their vars and defaults |
| `shortkey_run` | `id`, `vars` (only the changed ones), optional `out`, `cwd`, `run`, `args`, `timeout` | file path, exit code, trimmed stdout/stderr |
| `shortkey_show` | `id` | the template code (only when the logic must change) |
| `shortkey_save` | template text | saved to `~/.claude-shortkey/templates/` |
| `shortkey_generate` | `task`, `lang` | a cheap or local model writes a new template and saves it |
| `shortkey_stats` | nothing | runs and estimated tokens saved |

## Built-in templates

| id | does |
|---|---|
| `py-http-get` / `js-fetch-json` / `go-http-get` | HTTP request, pretty-printed response |
| `py-csv-summary` | rows, columns, numeric stats, top values |
| `py-json-query` | value at a dotted path (`items.*.name`) |
| `py-sqlite-query` | create table, insert rows, query, print a table |
| `py-find-files` / `sh-find-large` | find files by pattern or size |
| `py-batch-rename` | regex rename (dry run by default) |
| `py-regex-extract` / `js-grep-lines` | extract matches, grep lines |
| `py-word-freq` | text statistics and word counts |
| `py-cli-skeleton` | argparse CLI starter |
| `py-http-server` / `js-http-server` | small JSON API (written, not auto-run) |
| `sh-backup-dir` | timestamped tar.gz with rotation |

## Template format

A template is a `.tpl` file: a JSON header, a line with only `---`, then the code.

```text
{
  "id": "py-hello",
  "lang": "python",
  "desc": "Greet someone N times",
  "tags": ["hello", "greet", "print"],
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
| `{{x\|q}}` | a quoted string literal (safe in Python, JS, Go) |
| `{{x\|sh}}` | a shell-quoted argument |
| `{{x\|json}}` | a JSON literal (lists, objects, `null`) |
| `{{x\|jsonq}}` | JSON text inside a string, for `json.loads(...)` |
| `{{x\|snake}}` `{{x\|camel}}` `{{x\|pascal}}` `{{x\|upper}}` `{{x\|lower}}` | case conversions |

Optional header keys: `"autorun": false` (for servers), `"run": ["python3", "{file}"]` (a custom run command), `"run_args": ["--help"]`.
A var without `"default"` is required.

Templates load from, in order (later ones override earlier ones with the same id):
1. `templates/` in this repo
2. folders listed in `SHORTKEY_TEMPLATES` (separated by `:`, or `;` on Windows): useful for team template repos
3. `~/.claude-shortkey/templates/` (where `shortkey_save` and `shortkey_generate` write)

## Configuration (environment variables)

| Variable | Default | Meaning |
|---|---|---|
| `SHORTKEY_HOME` | `~/.claude-shortkey` | user templates and stats |
| `SHORTKEY_TEMPLATES` | none | extra template folders |
| `SHORTKEY_MAX_OUTPUT` | `2000` | max characters of program output returned to Claude |
| `SHORTKEY_TIMEOUT` | `60` | seconds before a run is stopped |
| `SHORTKEY_PROVIDER` | `anthropic` | `anthropic` or `openai` (any OpenAI-compatible API) |
| `SHORTKEY_MODEL` | `claude-haiku-5-5` | model that writes new templates |
| `SHORTKEY_API_URL` | provider default | e.g. `http://localhost:11434/v1/chat/completions` |
| `ANTHROPIC_API_KEY` / `SHORTKEY_API_KEY` | none | key for the generation model |

**Free local generation with Ollama:**

```bash
ollama pull qwen2.5-coder:7b
export SHORTKEY_PROVIDER=openai
export SHORTKEY_MODEL=qwen2.5-coder:7b
```

In Claude Code, you can put these variables in the `env` block of the server entry in `.mcp.json`.

## When it helps, and when it doesn't

- ✅ Repeated, common scripts: data checks, fetches, file chores, scaffolds.
- ✅ Teams: share a template folder, and every repeated task costs a few tokens.
- ❌ One-line commands, or code that is mostly custom logic. Claude still has to write that.
- The six tool definitions cost about 540 **input** tokens per session. Input tokens are cheaper than output tokens and usually cached, so a few uses per session cover that cost.

## Safety

`shortkey_run` writes and **executes code on your machine** with your user permissions.
Claude Code asks before each MCP tool call unless you allow it. Review templates from other people before adding them.
Rename templates default to dry runs, and server templates are never started automatically.

## Contributing

Add templates in `templates/` (the file name must equal the `id`), then run:

```bash
python3 -m unittest discover -s tests -v
```

The tests start the MCP server, call it the way Claude does, run real templates, and check that every template renders and is valid syntax.

## License

MIT
