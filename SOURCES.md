# Template sources and licenses

All built-in templates were written for this project and are MIT licensed like the rest of the repo.
They implement common tasks in each language's usual style, using only the standard library.
No code was copied from the collections below.

This file lists outside collections that **may** be adapted into new templates, and those that **must not**.
When you adapt code, record it in the template header:

```json
"source_url": "https://github.com/rust-lang-nursery/rust-cookbook",
"license": "CC0-1.0"
```

`shortkey_show` prints these fields.

## OK to adapt

| Collection | Languages | License | Notes |
|---|---|---|---|
| [Rust Cookbook](https://github.com/rust-lang-nursery/rust-cookbook) | Rust | CC0-1.0 | Common tasks with popular crates |
| [30 seconds of code](https://github.com/Chalarangelo/30-seconds-of-code) | JS, CSS, Python and others | CC-BY-4.0 | **Credit required** (`source_url`, `license`) |
| [TheAlgorithms](https://github.com/TheAlgorithms) | Python, Java and others | MIT (most repos) | **Check each repo**: TheAlgorithms/C-Sharp is GPL-3.0 |
| [.NET samples](https://github.com/dotnet/samples) | C#, F# | Code MIT (docs CC-BY-4.0) | |
| [Flutter samples](https://github.com/flutter/samples) | Dart, Flutter | BSD-3-Clause | Keep the copyright header |
| [Dart samples](https://github.com/dart-lang/samples) | Dart | BSD-3-Clause | Keep the copyright header |
| [Progress OpenEdge samples](https://github.com/progress/openedge-samples) | OpenEdge ABL | Apache-2.0 | |
| [Progress ADE](https://github.com/progress/ade) | OpenEdge ABL | Apache-2.0 | Source of the OpenEdge.Net HTTP client |
| [Arcane Algorithm Archive](https://github.com/algorithm-archivists/algorithm-archive) | many | Code MIT (text CC-BY-NC/SA) | Code only |

## Do not adapt

| Collection | Why |
|---|---|
| Rosetta Code | GFDL 1.2: copyleft, incompatible with MIT |
| TheAlgorithms/C-Sharp | GPL-3.0 |
| SourceMaking | CC BY-NC-ND: no derivatives, non-commercial |
| Any CC-BY-SA or GPL source | Share-alike would force a license change |
| Programming-Idioms.org | License unclear: verify before use |

## Language references used for the untested templates

- OpenEdge ABL: [ABL Syntax Reference](https://docs.progress.com/bundle/abl-reference/page/ABL-Syntax-Reference.html),
  [OpenEdge HTTP client](https://docs.progress.com/bundle/openedge-abl-develop-http-clients/page/Develop-an-HTTP-client-application-in-ABL.html),
  [JSON object model](https://docs.progress.com/bundle/openedge-abl-use-json/page/Parse-JSON-strings-into-objects-and-arrays.html)
- Dart / Flutter: [dart.dev](https://dart.dev/libraries), [api.flutter.dev](https://api.flutter.dev)
- Google Apps Script: [Apps Script reference](https://developers.google.com/apps-script/reference),
  [clasp](https://github.com/google/clasp)

## Suggesting a source

Open an issue with a link. If its license allows it, templates are adapted, credited in their header, and listed here.
