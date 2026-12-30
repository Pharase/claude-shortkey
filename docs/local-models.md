# Hybrid workflow: Claude Code teaches, a local model reuses

shortkey stores every template as a plain file in `~/.claude-shortkey/templates/`, and its tools are a
standard MCP server. Any MCP client can use the same folder. A practical split:

| Role | Tool | What it does |
|---|---|---|
| **Teacher** | Claude Code with the plugin | Writes new code; the learning hook turns repeated code into templates; `shortkey_save` keeps good one-offs |
| **Fast executor** | A local model (e.g. `qwen2.5-coder:7b` in Ollama) through an MCP client such as Continue | Finds templates and fills in values; writes only the `body` of a universal skeleton when nothing fits |

Both point at the same `SHORTKEY_HOME`, so what Claude Code learns today, the local model can run
tomorrow, offline and at no cost, once you have approved it (see [Approving learned templates](#5-approving-learned-templates)).

## Why this suits small models

Small models are good at choosing from a list and filling in values, and weaker at writing whole programs.
shortkey turns most tasks into the first kind:

- `shortkey_find` returns at most 3 candidates, each with its variables and defaults.
- Every learned template starts with a comment block that says exactly what may change:
  ```python
  # shortkey learned template auto-count-hits-1a2b3c: Count lines in a log file that contain a word — learned from count_hits, seen 3x
  # VARS: path (str, file or folder path) = "c.log"; word (str, value that changed between runs) = "TIMEOUT"
  # RETURNS: prints its result to stdout; non-zero exit code on error
  # Change only the VARS values; keep the rest of the code as is.
  ```
- Every universal skeleton marks the only place to write code, and what is in scope there:
  ```python
  def main(args):
      # BODY: write only the core logic here. In scope: args (list of str), read_text(path), write_text(path, text), json, os, re, sys, Path.
      # VARS: body (required), imports and helpers (optional). Everything else stays as is.
      # RETURNS: print results to stdout; errors are caught and exit with code 1.
      {{body|indent4}}
  ```
- Values are escaped by shortkey for each language (`{{x|q}}`), so the model never writes quotes or escapes.
- `shortkey_generate` guards a local model writing new templates: temperature 0, a worked example in the
  prompt, and validation (format, declared and used variables, defaults, 5–8 tags, syntax check). A rejected
  answer gets one retry with the reason; a second failure saves nothing.

## Setup

### 1. Claude Code (teacher)

Install the plugin (see the README). Learned templates go to `~/.claude-shortkey/templates/`.

### 2. Ollama

```bash
ollama pull qwen2.5-coder:7b          # a model that supports tool calls
```

Optional: let shortkey use it to write new templates:

```bash
export SHORTKEY_API_URL=http://localhost:11434/v1/chat/completions
export SHORTKEY_MODEL=qwen2.5-coder:7b
```

### 3. An MCP client for the local model (example: Continue)

In Continue's `config.yaml` (check Continue's docs for the current syntax of your version):

```yaml
models:
  - name: Qwen2.5 Coder 7B
    provider: ollama
    model: qwen2.5-coder:7b
    roles: [chat, edit]

mcpServers:
  - name: shortkey
    command: python3
    args: ["/absolute/path/to/claude-shortkey/server/shortkey.py"]
    env:
      SHORTKEY_HOME: "/Users/you/.claude-shortkey"   # the same folder Claude Code uses

rules:
  - uses: file://absolute/path/to/claude-shortkey/rules/shortkey-local.md
```

Any other MCP client works the same way: run `server/shortkey.py` with `SHORTKEY_HOME` set to the shared folder.

### 4. Sharing with a team

Put templates in a git repository and list it in `SHORTKEY_TEMPLATES` (`:`-separated, `;` on Windows) for
everyone, local models included. Personal learned templates stay in each person's `SHORTKEY_HOME`.

### 5. Approving learned templates

A learned template (`auto-*`) runs only after you approve it. Claude Code asks you the first time. The approval is saved in
`SHORTKEY_HOME`, so it also counts for the local model. If your MCP client cannot ask, approve the template in a terminal:

```bash
python3 /absolute/path/to/claude-shortkey/server/shortkey.py approve <id>
```

On Windows, use `python` or `py` if `python3` is not found. It shows the full code first. A template that changes needs approval again. Use the same `SHORTKEY_HOME` in that terminal.

## Tips

- Keep `SHORTKEY_MIN_SCORE` at 2.5. When a local model gets "no template", it receives the universal skeleton
  instead of a weak match. Weak matches are where small models go wrong.
- Use `python3 scripts/check_runtimes.py` on the machine that runs the local model: it lists what is
  missing and how to install it.
- `shortkey_learn list` shows what Claude Code is about to learn; `shortkey_learn forget <id>` removes
  anything you don't want a local model to reuse.
