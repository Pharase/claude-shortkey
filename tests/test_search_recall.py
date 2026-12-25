"""Search quality benchmark for TemplateIndex.

Queries are realistic, noisy, synonym-heavy, use language aliases and contain typos.
Each targets one of the 16 original templates (and a few Apps Script ones), searched against the full library
(all languages), so other languages' look-alike templates act as distractors.

Run:  python3 -m unittest tests.test_search_recall -v
"""
import os
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
os.environ["SHORTKEY_HOME"] = tempfile.mkdtemp()  # no usage stats or user templates
sys.path.insert(0, str(ROOT / "server"))
import shortkey  # noqa: E402
from indexer import TemplateIndex  # noqa: E402

# (query, lang, expected id)
CASES = [
    ("fetch a url and print the response", "python", "py-http-get"),
    ("download json from an api endpoint", "py", "py-http-get"),
    ("curl a web page", "python3", "py-http-get"),
    ("make an http request", "golang", "go-http-get"),
    ("get url status code", "go", "go-http-get"),
    ("call rest api and pretty print json", "node", "js-fetch-json"),
    ("post json to a webhook", "js", "js-fetch-json"),
    ("summarize a csv file", "python", "py-csv-summary"),
    ("sumarize cvs columns stats", "py", "py-csv-summary"),
    ("describe spreadsheet data", "python", "py-csv-summary"),
    ("read json file and get nested value", "python", "py-json-query"),
    ("jq style query on json", "py", "py-json-query"),
    ("extract field from json path", "python", "py-json-query"),
    ("find large files in a folder", "python", "py-find-files"),
    ("search directory for *.log files by size", "py", "py-find-files"),
    ("sqlite insert rows and select", "python", "py-sqlite-query"),
    ("run sql query on a local db", "py", "py-sqlite-query"),
    ("simple rest api server", "python", "py-http-server"),
    ("serve json endpoint backend", "py", "py-http-server"),
    ("node http server with health check", "node", "js-http-server"),
    ("extract all emails from a text file", "python", "py-regex-extract"),
    ("regex extract urls from log", "py", "py-regex-extract"),
    ("bulk rename files replace spaces", "python", "py-batch-rename"),
    ("batch renaming of filenames", "py", "py-batch-rename"),
    ("count word frequency in a document", "python", "py-word-freq"),
    ("top words statistics text", "py", "py-word-freq"),
    ("command line tool boilerplate with argparse", "python", "py-cli-skeleton"),
    ("cli arguments skeleton", "py", "py-cli-skeleton"),
    ("grep lines containing error in a log", "node", "js-grep-lines"),
    ("filter lines matching pattern", "javascript", "js-grep-lines"),
    ("backup a directory to tar.gz", "bash", "sh-backup-dir"),
    ("archive folder with timestamp zip", "zsh", "sh-backup-dir"),
    ("find biggest files disk usage cleanup", "sh", "sh-find-large"),
    ("what is eating my disk space", "shell", "sh-find-large"),
    ("send personalized emails from a spreadsheet", "gs", "gas-mail-merge"),
    ("append a row to google sheets", "apps script", "gas-sheet-append"),
    ("list unread gmail threads", "gas", "gas-gmail-search"),
    ("run my function every day on a schedule", "googlescript", "gas-time-trigger"),
]

UNRELATED = [
    ("quantum teleportation spaceship", "python"),
    ("bake a chocolate cake recipe", ""),
    ("train a neural network on gpu", "python"),
    ("send an sms to my mother", ""),
    ("translate this poem into french", ""),
]


class SearchRecall(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.index = TemplateIndex(shortkey.load_templates())

    def test_recall(self):
        at1 = at3 = 0
        misses = []
        for q, lang, want in CASES:
            ids = [t["id"] for _, t, _ in self.index.search(q, lang, top_k=3)]
            at1 += bool(ids) and ids[0] == want
            at3 += want in ids
            if not ids or ids[0] != want:
                misses.append(f"{q!r} [{lang}] -> {ids} (want {want})")
        n = len(CASES)
        print(f"\nRecall@1 = {at1}/{n} = {at1 / n:.0%}   Recall@3 = {at3}/{n} = {at3 / n:.0%}")
        for m in misses:
            print("  miss@1:", m)
        self.assertGreaterEqual(n, 25)
        self.assertGreaterEqual(at1 / n, 0.85)
        self.assertGreaterEqual(at3 / n, 0.95)

    def test_unrelated_queries_return_nothing(self):
        for q, lang in UNRELATED:
            self.assertEqual(self.index.search(q, lang), [], q)

    def test_language_filter_and_fallback(self):
        hits = self.index.search("summarize csv", "python")
        self.assertTrue(all(t["lang"] == "python" for _, t, _ in hits))
        # no Go CSV template exists: fall back to other languages, marked as such
        hits = self.index.search("summarize csv file", "go")
        self.assertTrue(hits and all(note == "other language" for _, _, note in hits))

    def test_usage_boost(self):
        plain = TemplateIndex(shortkey.load_templates())
        used = TemplateIndex(shortkey.load_templates(), usage={"py-find-files": 50})
        s0 = plain.search("find files", "python")[0][0]
        s1 = [s for s, t, _ in used.search("find files", "python") if t["id"] == "py-find-files"][0]
        self.assertAlmostEqual(s1 - s0, 0.15 * __import__("math").log1p(50), places=3)


class EmbeddingRerank(unittest.TestCase):
    """Fake Ollama /api/embeddings server: checks blending and the SHA-256 cache."""

    def test_rerank_and_cache(self):
        import json
        import threading
        from http.server import BaseHTTPRequestHandler, HTTPServer
        import indexer

        calls = []

        class Fake(BaseHTTPRequestHandler):
            def do_POST(self):
                prompt = json.loads(self.rfile.read(int(self.headers["content-length"])))["prompt"]
                calls.append(prompt)
                vec = [float(prompt.lower().count(w)) for w in ("csv", "http", "json", "file", "server")]
                body = json.dumps({"embedding": vec}).encode()
                self.send_response(200)
                self.end_headers()
                self.wfile.write(body)

            def log_message(self, *a):
                pass

        httpd = HTTPServer(("127.0.0.1", 0), Fake)
        threading.Thread(target=httpd.serve_forever, daemon=True).start()
        cache = Path(tempfile.mkdtemp()) / "embed_cache.json"
        saved = (indexer.EMBED_MODEL, indexer.EMBED_URL, indexer.EMBED_CACHE, indexer._cache)
        try:
            indexer.EMBED_MODEL, indexer.EMBED_URL = "fake", f"http://127.0.0.1:{httpd.server_port}/api/embeddings"
            indexer.EMBED_CACHE, indexer._cache = cache, None
            idx = TemplateIndex(shortkey.load_templates())
            first = idx.search("summarize csv file", "python")
            self.assertEqual(first[0][1]["id"], "py-csv-summary")
            self.assertTrue(cache.exists())
            n = len(calls)
            idx.search("summarize csv file", "python")
            self.assertEqual(len(calls), n + 1)  # only the query is embedded again
        finally:
            indexer.EMBED_MODEL, indexer.EMBED_URL, indexer.EMBED_CACHE, indexer._cache = saved
            httpd.shutdown()


if __name__ == "__main__":
    unittest.main()
