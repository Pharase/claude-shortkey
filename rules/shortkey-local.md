# Rules for using shortkey (for local and small models)

You have shortkey tools. Use them for any small, common script instead of writing code.

1. Call `shortkey_find` with 2-6 words and the language, e.g. `{"task": "csv summary", "lang": "python"}`.
2. If a result fits, call `shortkey_run` with its `id` and ONLY the variables you change:
   `{"id": "py-csv-summary", "vars": {"path": "sales.csv"}}`.
   - Use the variable names exactly as listed. Do not invent new variables.
   - Give plain values. Never add quotes or escape characters: shortkey escapes values for the language.
   - Numbers are numbers: `{"top": 5}`, not `{"top": "5"}`.
3. If `shortkey_find` returns a universal skeleton (`<lang>-universal`), call `shortkey_run` with `body` only:
   - `body` is the core logic, just statements. No imports, no main function, no error handling.
   - Use only what the BODY comment lists as in scope (for Python: `args`, `read_text`, `write_text`, `json`, `os`, `re`, `sys`, `Path`).
   - Put extra imports in `imports` and extra functions in `helpers`, only if needed.
4. Read only the result. Do not print the generated file unless the run failed.
5. If the run failed, read the error, change one variable or the body, and run again. At most 2 retries.
6. Templates whose comments say `VARS:` list everything you may change. Keep the rest of the code as is.
7. If a result says `not run` because a learned template (`auto-*`) is not approved, stop and tell the user why.
   Give them the `approve` command if the result shows one. Never run that code another way.
8. Never put passwords, API keys or tokens in variables.
