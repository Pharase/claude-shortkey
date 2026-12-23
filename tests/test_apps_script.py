"""Google Apps Script templates (gas-*): run each one under Node against in-memory fakes.

Apps Script only runs on Google's servers, so these tests use tests/apps_script_fakes.js: small
stand-ins for SpreadsheetApp, DriveApp, GmailApp, MailApp and the other services the templates use.
They check that every template parses as a classic script, that its top-level code calls no service,
that its entry function exists, and that the entry function does the right thing with sample data.
Real behaviour on Google's servers is not tested here: the templates stay marked "untested".

Run:  python3 -m unittest tests.test_apps_script -v   (skipped when node is not installed)
"""
import json
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "server"))
import shortkey  # noqa: E402

FAKES = ROOT / "tests" / "apps_script_fakes.js"
NODE = shutil.which("node")

PEOPLE = [["email", "name", "score"], ["ann@example.com", "Ann", 88], ["bob@example.com", "Bob", 72], ["", "Nobody", 1]]

# id -> (vars, fixtures, check(record, stdout))
SCENARIOS = {
    "gas-universal": ({"body": 'const sh = getSheet_("Data");\nwriteRows_(sh, [{a: 1}]);\nconsole.log("rows", readRows_(sh).length);'},
                      {}, lambda r, out: ("rows 1" in out and r["sheets"]["Data"] == [["a"], [1]])),
    "gas-http-get": ({"url": "https://api.example/x", "method": "POST", "body": {"k": 1}},
                     {"fetch": {"code": 201, "text": '{"ok":true}'}},
                     lambda r, out: (r["result"] == 201 and r["fetch"]["options"]["method"] == "post"
                                     and json.loads(r["fetch"]["options"]["payload"]) == {"k": 1}
                                     and '"ok": true' in out)),
    "gas-http-server": ({}, {"calls": [["doPost", [{"postData": {"contents": '{"name":"a"}'}}]],
                                      ["doPost", [{"postData": {"contents": '{"name":"b"}'}}]],
                                      ["doGet", [{"parameter": {}}]]]},
                        lambda r, out: r["result"] == {"items": [{"name": "a", "id": 1}, {"name": "b", "id": 2}]}),
    "gas-csv-summary": ({}, {"drive": [{"name": "data.csv", "text": "\ufeffname,age\nann,31\nbob,25\n"}]},
                        lambda r, out: "rows: 2" in out and "age: numeric n=2 min=25 max=31" in out),
    "gas-find-files": ({"pattern": "*.pdf", "min_kb": 1},
                       {"drive": [{"name": "a.pdf", "size": 4096}, {"name": "b.pdf", "size": 10}, {"name": "c.txt", "size": 9999},
                                  {"name": "D.PDF", "size": 8192}]},
                       lambda r, out: [f["name"] for f in r["result"]] == ["D.PDF", "a.pdf"]),
    "gas-sheet-summary": ({"sheet": "People"}, {"sheets": {"People": PEOPLE}},
                          lambda r, out: "rows: 3" in out and "score: numeric n=3 min=1 max=88" in out),
    "gas-sheet-append": ({"rows": [{"name": "x", "value": 2}, {"name": "y", "extra": True}], "add_timestamp": False},
                         {"sheets": {"Log": [["name", "value"], ["old", 1]]}},
                         lambda r, out: r["sheets"]["Log"] == [["name", "value", "extra"], ["old", 1],
                                                               ["x", 2, ""], ["y", "", True]]),
    "gas-gmail-search": ({}, {"threads": [{"from": "a@x", "subject": "Hi", "date": "2026-12-01T10:00:00Z", "count": 2}]},
                         lambda r, out: "2026-12-01 10:00 | a@x | Hi (2)" in out),
    "gas-mail-merge": ({"sheet": "People", "subject": "Score for {name}", "body": "{name}: {score} ($x {missing})",
                        "dry_run": False},
                       {"sheets": {"People": PEOPLE}},
                       lambda r, out: (r["sent"] == [
                           {"to": "ann@example.com", "subject": "Score for Ann", "body": "Ann: 88 ($x {missing})"},
                           {"to": "bob@example.com", "subject": "Score for Bob", "body": "Bob: 72 ($x {missing})"}]
                           and r["sheets"]["People"][0][-1] == "sent" and r["sheets"]["People"][1][-1])),
    "gas-calendar-events": ({}, {"events": [{"title": "Standup", "start": "2026-12-24T09:00:00Z",
                                             "end": "2026-12-24T09:15:00Z"}]},
                            lambda r, out: "2026-12-24 09:00 - 09:15  Standup" in out),
    "gas-doc-from-template": ({"template_id": "file0", "values": {"name": "Ann", "a.b": "$1"}},
                              {"drive": [{"name": "Template"}]},
                              lambda r, out: (r["created"] == ["Letter for Ann"]
                                              and r["replaced"] == {"\\{name\\}": "Ann", "\\{a\\.b\\}": "$1"})),
    "gas-time-trigger": ({"function_name": "report", "every_hours": 6}, {"calls": [["installTrigger", []], ["installTrigger", []]]},
                         lambda r, out: r["triggers"][-1] == {"fn": "report", "hours": 6}),
    "gas-custom-menu": ({}, {}, lambda r, out: r["menu"] == {"title": "Tools", "items": [["Say hello", "sayHello"]]}),
}


@unittest.skipUnless(NODE, "node is not installed")
class AppsScriptTemplates(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tpls = {k: v for k, v in shortkey.load_templates().items() if v["lang"] == "appsscript"}
        cls.work = Path(tempfile.mkdtemp())

    @classmethod
    def tearDownClass(cls):
        shutil.rmtree(cls.work, ignore_errors=True)

    def run_tpl(self, tid, values, fixtures):
        t = self.tpls[tid]
        code, unknown = shortkey.render(t, values)
        self.assertEqual(unknown, [], tid)
        src, fx = self.work / f"{tid}.gs", self.work / f"{tid}.json"
        src.write_text(code, encoding="utf-8")
        fx.write_text(json.dumps(fixtures), encoding="utf-8")
        p = subprocess.run([NODE, str(FAKES), str(src), t["entry"], str(fx)], capture_output=True, text=True,
                           timeout=60, cwd=str(self.work))
        self.assertEqual(p.returncode, 0, f"{tid}: {p.stdout}{p.stderr}")
        out, _, last = p.stdout.rstrip().rpartition("\n")
        self.assertTrue(last.startswith("RESULT "), f"{tid}: {p.stdout}")
        return json.loads(last[len("RESULT "):]), out

    def test_every_template_has_a_scenario_and_an_entry(self):
        self.assertEqual(sorted(self.tpls), sorted(SCENARIOS))
        for tid, t in self.tpls.items():
            self.assertTrue(t.get("entry"), f"{tid}: header needs 'entry' (the function to run)")
            self.assertTrue(t.get("untested"), f"{tid}: Apps Script templates are not run on Google's servers here")

    def test_defaults_load_and_entry_runs(self):
        for tid in self.tpls:
            if tid in ("gas-csv-summary", "gas-doc-from-template", "gas-sheet-summary", "gas-mail-merge"):
                continue  # need a file or sheet: covered by the scenarios
            with self.subTest(tid):
                self.run_tpl(tid, {}, {})

    def test_scenarios(self):
        for tid, (values, fixtures, check) in SCENARIOS.items():
            with self.subTest(tid):
                record, out = self.run_tpl(tid, values, fixtures)
                self.assertTrue(check(record, out), f"{tid}: unexpected result\n{out}\n{json.dumps(record)[:1500]}")

    def test_mail_merge_dry_run_sends_nothing(self):
        record, out = self.run_tpl("gas-mail-merge", {"sheet": "People"}, {"sheets": {"People": PEOPLE}})
        self.assertEqual(record["sent"], [])
        self.assertIn("would send 2 email(s)", out)
        self.assertEqual(record["sheets"]["People"], PEOPLE)


if __name__ == "__main__":
    unittest.main()
