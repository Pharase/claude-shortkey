#!/usr/bin/env python3
"""Structural lint for OpenEdge ABL procedure files (no OpenEdge needed).

    python3 scripts/abl_lint.py file.p [more.p ...]

Checks the rules that most often break ABL code:
  * strings are closed; ~ escapes are complete
  * no braces outside strings and comments (a brace starts an include file)
  * every statement ends with a period
  * every block (DO:, REPEAT:, FOR EACH ...:, PROCEDURE/FUNCTION/METHOD/CLASS x:,
    CATCH/FINALLY:, CASE ...:) has a matching END
  * USING statements come before all other statements
This is a lint, not a compiler: it cannot check types, tables or class names.
Exit code 1 when a problem is found. Stdlib only.
"""
import re
import sys

BLOCK_START = re.compile(
    r"^(?:\w+\s*:\s*)?(?:DO\b|REPEAT\b|FOR\s+(?:EACH|FIRST|LAST)\b|PROCEDURE\b|FUNCTION\b|METHOD\b|CLASS\b|"
    r"CONSTRUCTOR\b|DESTRUCTOR\b|CATCH\b|FINALLY\b|CASE\b|INTERFACE\b|ON\b.*\bDO\b|.*\bTHEN\s+DO\b|.*\bELSE\s+DO\b)",
    re.I)
END = re.compile(r"^END\b(?:\s+(?:CASE|CATCH|FINALLY|PROCEDURE|FUNCTION|METHOD|CLASS|CONSTRUCTOR|DESTRUCTOR|"
                 r"INTERFACE))?\s*\.?$", re.I)


def strip_strings_comments(text):
    """Replace string contents and comments with spaces; report unclosed strings/comments."""
    out, i, n, problems, line = [], 0, len(text), [], 1
    while i < n:
        c = text[i]
        if c == "\n":
            line += 1
        if text.startswith("/*", i):
            j, depth = i + 2, 1
            while j < n and depth:
                if text.startswith("/*", j):
                    depth += 1
                    j += 2
                elif text.startswith("*/", j):
                    depth -= 1
                    j += 2
                else:
                    j += 1
            if depth:
                problems.append(f"line {line}: comment not closed")
            seg = text[i:j]
            out.append(re.sub(r"[^\n]", " ", seg))
            line += seg.count("\n") - (1 if c == "\n" else 0)
            i = j
            continue
        if c in "\"'":
            j = i + 1
            while j < n and text[j] != c:
                if text[j] == "~":
                    j += 1
                    if j >= n:
                        break
                elif text[j] == "{":
                    problems.append(f"line {line}: '{{' inside a string must be written ~{{ (else it is an include)")
                j += 1
            if j >= n:
                problems.append(f"line {line}: string not closed")
            seg = text[i:j + 1]
            out.append('"' + re.sub(r"[^\n]", "x", seg[1:-1]) + '"')
            line += seg.count("\n")
            i = j + 1
            continue
        out.append(c)
        i += 1
    return "".join(out), problems


def statements(code):
    """Split into statements on periods followed by whitespace or end (ABL statement terminator)."""
    parts = re.split(r"\.(?=\s|$)|:(?=\s*\n)", code)
    return parts


def lint(text, name="<abl>"):
    code, problems = strip_strings_comments(text)
    for no, line in enumerate(code.splitlines(), 1):
        if "{" in line or "}" in line:
            problems.append(f"line {no}: brace outside a string starts an include reference")
    # statements and blocks: a statement ends at "." or ":" followed by whitespace (or end of file).
    # A colon followed directly by a name is a method/attribute call (hQry:GET-NEXT), not a block.
    depth, seen_other = 0, False
    for m in re.finditer(r"[\s\S]*?(?:[.:](?=\s|$)|$)", code):
        stmt = m.group(0)
        body = " ".join(stmt.split())
        if not body:
            continue
        line = code.count("\n", 0, m.start() + len(stmt) - len(stmt.lstrip())) + 1
        opens = body.endswith(":")
        text_ = body.rstrip(".:").strip()
        if not text_:
            continue
        if re.match(r"USING\b", text_, re.I):
            if seen_other:
                problems.append(f"line {line}: USING must come before other statements")
            continue
        if not re.match(r"(BLOCK-LEVEL|ROUTINE-LEVEL)\b", text_, re.I):
            seen_other = True
        if opens:
            if re.match(r"(WHEN|OTHERWISE)\b", text_, re.I):
                continue
            if BLOCK_START.match(text_) or re.search(r"\b(DO|REPEAT|THEN|ELSE)\b", text_, re.I):
                depth += 1
                continue
            problems.append(f"line {line}: ':' ends a statement that does not open a block: {text_[:60]}")
            continue
        if END.match(text_ + "."):
            depth -= 1
            if depth < 0:
                problems.append(f"line {line}: END without an open block")
                depth = 0
            continue
        if not body.endswith("."):
            problems.append(f"line {line}: statement does not end with a period: {text_[:60]}")
    if depth > 0:
        problems.append(f"{depth} block(s) not closed with END")
    return [f"{name}: {p}" for p in problems]


def main():
    bad = []
    for f in sys.argv[1:]:
        with open(f, encoding="utf-8") as fh:
            bad += lint(fh.read(), f)
    for b in bad:
        print(b)
    if not bad:
        print(f"ok: {len(sys.argv) - 1} file(s)")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
