# Privacy

Last updated: 2026-12-30

**Shortkey Code keeps its data on your computer. It has no account, no analytics and no telemetry, and it sends nothing to the author.**

## What the plugin records

**Auto-learning is on by default.** After Claude writes or edits a code file, or runs one with a Bash or PowerShell command, a hook reads that file on your computer. This includes files you wrote yourself, if Claude edits or runs them. The first time it runs, Claude Code shows you a notice.

Everything is stored in `~/.claude-shortkey/` (or the folder set in `SHORTKEY_HOME`):

| File | What is in it |
|---|---|
| `learn/seen/` | One file per code shape: the code, including its comments and values, up to 8 earlier sets of values, the file's path, and when it was seen |
| `learn/ignored.json` | Fingerprints of code you told it to forget |
| `learn/handwritten.json` | How often code was written by hand although a template existed |
| `learn/fp_index.json` | An index of the templates |
| `learn/notice_shown`, `python_missing_shown`, `learn/lock` | Empty files: the first two note that a message was already shown; the lock keeps two programs from writing at the same time |
| `templates/` | Templates that were learned, saved or generated, including default values taken from your code |
| `approved.json` | Which learned templates you allowed to run |
| `stats.json` | How often each template ran, and how many characters it saved |
| `bin_cache/` | Compiled programs, so they start faster |
| `embed_cache.json` | Search data, only if you turn on embeddings |

Programs made from templates are written to `shortkey_out/` in your project, or to the path Claude chooses.

**Not recorded:** files under 5 lines or over 20,000 characters, files run in a way the hook does not recognize, files that are not in a supported language, files in folders such as `.git`, `node_modules`, `venv`, `dist` and `build`, and code that looks like it contains a password, key or token. That last check looks for known patterns, so **it can miss a secret**. Don't keep secrets in code.

There is no automatic expiry: the data stays until you delete it. A damaged file is kept next to the new one as `*.damaged-<time>`.

## What can leave your computer

The learning hook makes no network requests. These are the only ways data can leave:

- **Your Claude conversation.** Claude sees the results of the plugin's tools, such as template names, default values, file names and program output. The hook can also tell Claude that a file matches a template, with the values in that file. This becomes part of your conversation, which Anthropic handles under its own terms.
- **A model you set up yourself.** Both options are off by default, and their default address is your own computer:
  - `SHORTKEY_MODEL`: sends the task description to `SHORTKEY_API_URL` to write a new template.
  - `SHORTKEY_EMBED_MODEL`: sends search words and template descriptions to `SHORTKEY_EMBED_URL`.
- **Programs you ask Claude to run.** A template that downloads a web page, for example, connects to that address, and some languages' build tools can download packages.

The plugin never reads API keys from your environment.

## Your choices

- **Turn learning off:** add this to `~/.claude/settings.json`, then restart Claude Code:
  ```json
  { "env": { "SHORTKEY_LEARN": "0" } }
  ```
- **See what was recorded:** ask Claude to run `shortkey_learn list`, or open the files above.
- **Delete one item:** ask Claude to run `shortkey_learn forget <id>`. Only a fingerprint is kept, so the same code is not learned again.
- **Delete everything:** delete the `~/.claude-shortkey/` folder. This also deletes templates you saved. To delete only what was learned, delete its `learn/` folder and the files named `templates/auto-*.tpl`. Claude Code then shows the first-run notice again.

Uninstalling the plugin does not delete this folder.

## Questions

Open an issue at https://github.com/Pharase/claude-shortkey/issues. Issues are public, so leave out private code.
