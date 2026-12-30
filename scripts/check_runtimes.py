#!/usr/bin/env python3
"""Check which language runtimes shortkey templates can use on this machine.

    python3 scripts/check_runtimes.py            # table + install commands for what is missing
    python3 scripts/check_runtimes.py --json     # machine-readable
    python3 scripts/check_runtimes.py --strict   # exit 1 if any runtime is missing or too old

A missing runtime never breaks shortkey: templates for that language are still written,
just not run. Stdlib only.
"""
import json
import os
import platform
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "server"))
from learn import which  # noqa: E402

# lang, label, commands (first found wins), version args, minimum version, install hints
REQS = [
    ("python", "Python", [sys.executable], ["--version"], (3, 9),
     {"apt": "sudo apt install python3", "brew": "brew install python", "winget": "winget install Python.Python.3.12"}),
    ("javascript", "Node.js (or bun / deno)", ["bun", "deno", "node"], ["--version"], None,
     {"apt": "sudo apt install nodejs", "brew": "brew install node  # or: brew install oven-sh/bun/bun",
      "winget": "winget install OpenJS.NodeJS"}),
    ("typescript", "TypeScript runner (bun / deno / tsx)", ["bun", "deno", "tsx", "npx"], ["--version"], None,
     {"npm": "npm install -g tsx", "brew": "brew install oven-sh/bun/bun", "winget": "winget install DenoLand.Deno"}),
    ("bash", "Bash", ["bash"], ["--version"], (3, 2),
     {"apt": "sudo apt install bash", "brew": "brew install bash", "winget": "use WSL or Git for Windows"}),
    ("go", "Go", ["go"], ["version"], (1, 18),
     {"apt": "sudo apt install golang", "brew": "brew install go", "winget": "winget install GoLang.Go"}),
    ("ruby", "Ruby", ["ruby"], ["--version"], (2, 7),
     {"apt": "sudo apt install ruby", "brew": "brew install ruby", "winget": "winget install RubyInstallerTeam.Ruby.3.3"}),
    ("php", "PHP", ["php"], ["--version"], (8, 0),
     {"apt": "sudo apt install php-cli", "brew": "brew install php", "winget": "winget install PHP.PHP.8.3"}),
    ("rust", "Rust (rustc)", ["rustc"], ["--version"], (1, 65),
     {"any": "curl https://sh.rustup.rs -sSf | sh", "winget": "winget install Rustlang.Rustup"}),
    ("java", "Java JDK (javac + java)", ["javac"], ["-version"], (17, 0),
     {"apt": "sudo apt install openjdk-21-jdk", "brew": "brew install openjdk@21",
      "winget": "winget install EclipseAdoptium.Temurin.21.JDK"}),
    ("csharp", ".NET SDK", ["dotnet"], ["--version"], (10, 0),
     {"apt": "sudo apt install dotnet-sdk-10.0", "brew": "brew install --cask dotnet-sdk",
      "winget": "winget install Microsoft.DotNet.SDK.10"}),
    ("c", "C compiler", ["gcc", "cc", "clang"], ["--version"], None,
     {"apt": "sudo apt install build-essential", "brew": "xcode-select --install", "winget": "use WSL (POSIX APIs)"}),
    ("cpp", "C++ compiler", ["g++", "c++", "clang++"], ["--version"], None,
     {"apt": "sudo apt install build-essential", "brew": "xcode-select --install", "winget": "use WSL (POSIX APIs)"}),
    ("powershell", "PowerShell 7", ["pwsh", "powershell"], ["-NoProfile", "-Command", "$PSVersionTable.PSVersion.ToString()"],
     (7, 0), {"apt": "see https://learn.microsoft.com/powershell/scripting/install/install-ubuntu",
              "brew": "brew install --cask powershell", "winget": "winget install Microsoft.PowerShell"}),
    ("r", "R (Rscript)", ["Rscript"], ["--version"], (4, 0),
     {"apt": "sudo apt install r-base-core", "brew": "brew install r", "winget": "winget install RProject.R"}),
    ("lua", "Lua", ["lua", "lua5.4", "lua5.3", "luajit"], ["-v"], (5, 3),
     {"apt": "sudo apt install lua5.4", "brew": "brew install lua", "winget": "winget install DEVCOM.Lua"}),
    ("kotlin", "Kotlin", ["kotlin"], ["-version"], (1, 9),
     {"any": "sdk install kotlin", "brew": "brew install kotlin", "winget": "winget install JetBrains.Kotlin.Compiler"}),
    ("dart", "Dart SDK", ["dart"], ["--version"], (3, 0),
     {"apt": "see https://dart.dev/get-dart", "brew": "brew tap dart-lang/dart && brew install dart",
      "winget": "winget install Google.DartSDK"}),
    ("flutter", "Flutter SDK", ["flutter"], ["--version"], (3, 10),
     {"any": "see https://docs.flutter.dev/get-started/install", "brew": "brew install --cask flutter"}),
    ("abl", "OpenEdge ABL (_progres)", ["_progres"], None, None,
     {"any": "install Progress OpenEdge (licensed): https://www.progress.com/openedge"}),
    ("appsscript", "Google Apps Script CLI (clasp)", ["clasp"], ["--version"], (2, 4),
     {"npm": "npm install -g @google/clasp  # then: clasp login", "any": "see https://github.com/google/clasp"}),
]


def version_of(cmd, args):
    if not args:
        return ""
    try:
        p = subprocess.run([cmd] + args, capture_output=True, encoding="utf-8", errors="replace", timeout=60)
    except (OSError, subprocess.TimeoutExpired):
        return ""
    return (p.stdout + p.stderr).strip()


def parse_version(text):
    m = re.search(r"(?:version\s*|v|go)?(\d+)\.(\d+)(?:\.(\d+))?", text)
    if m:
        return int(m.group(1)), int(m.group(2))
    m = re.search(r'"(\d+)(?:\.(\d+))?', text)   # java -version: "21.0.1"
    return (int(m.group(1)), int(m.group(2) or 0)) if m else None


def template_counts():
    counts = {}
    for f in (ROOT / "templates").glob("*.tpl"):
        try:
            lang = json.loads(f.read_text().split("\n---\n", 1)[0])["lang"]
        except (ValueError, KeyError):
            continue
        counts[lang] = counts.get(lang, 0) + 1
    return counts


def check():
    counts = template_counts()
    rows = []
    for lang, label, cmds, vargs, minimum, hints in REQS:
        found = next((c for c in cmds if os.path.isabs(c) or which(c)), None)
        row = {"lang": lang, "label": label, "templates": counts.get(lang, 0), "command": found,
               "version": None, "status": "missing", "hint": hints}
        if found:
            text = version_of(which(found) or found, vargs)
            ver = parse_version(text)
            row["version"] = ".".join(map(str, ver)) if ver else (text.splitlines()[0][:40] if text else "?")
            if minimum and ver and ver < minimum:
                row["status"] = f"too old (need {minimum[0]}.{minimum[1]}+)"
            else:
                row["status"] = "ok"
            if lang == "java" and not which("java"):
                row["status"] = "missing java launcher"
            if lang == "typescript" and found == "npx":
                row["status"] = "ok (npx tsx downloads on first run)"
        rows.append(row)
    return rows


def install_hint(hints):
    system = platform.system()
    order = {"Linux": ["apt", "npm", "any"], "Darwin": ["brew", "npm", "any"], "Windows": ["winget", "npm", "any"]}
    for k in order.get(system, ["any"]):
        if k in hints:
            return hints[k]
    return next(iter(hints.values()))


def main():
    sys.stdout.reconfigure(encoding="utf-8")     # the check marks crash a piped Windows console otherwise
    rows = check()
    if "--json" in sys.argv:
        print(json.dumps(rows, indent=2))
    else:
        print(f"{'language':<11} {'templates':>9}  {'status':<36} {'found':<9} version")
        for r in rows:
            mark = "✓" if r["status"].startswith("ok") else "✗"
            print(f"{r['lang']:<11} {r['templates']:>9}  {mark} {r['status']:<34} {r['command'] or '-':<9} "
                  f"{r['version'] or ''}")
        bad = [r for r in rows if not r["status"].startswith("ok")]
        if bad:
            print("\nTo enable the missing languages:")
            for r in bad:
                print(f"  {r['label']:<36} {install_hint(r['hint'])}")
        usable = sum(r["templates"] for r in rows if r["status"].startswith("ok"))
        total = sum(r["templates"] for r in rows)
        print(f"\n{usable}/{total} templates can run here. Templates for other languages are still written, "
              "just not run.")
    if "--strict" in sys.argv and any(not r["status"].startswith("ok") for r in rows):
        sys.exit(1)


if __name__ == "__main__":
    main()
