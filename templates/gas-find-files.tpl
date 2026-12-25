{
  "id": "gas-find-files",
  "lang": "appsscript",
  "family": "find-files",
  "desc": "Apps Script: find Google Drive files under a folder by name pattern and minimum size; list largest first",
  "tags": ["find", "files", "search", "drive", "glob", "size", "large", "folder", "list"],
  "untested": true,
  "entry": "main",
  "vars": {
    "root": {"default": "", "desc": "Drive folder ID; empty or '.' = all of My Drive"},
    "pattern": {"default": "*", "desc": "glob on the file name: * and ?"},
    "min_kb": {"default": 0, "type": "int"},
    "limit": {"default": 20, "type": "int"}
  }
}
---
// Run main(). Google Docs, Sheets and Slides report size 0; uploaded files report their real size.
const ROOT = {{root|q}};
const PATTERN = {{pattern|q}};
const MIN_KB = {{min_kb}};
const LIMIT = {{limit}};
const MAX_SCAN = 5000; // files and folders visited: stay well inside the 6-minute execution limit

function main() {
  const re = new RegExp("^" + PATTERN.replace(/[.+^${}()|[\]\\]/g, "\\$&").replace(/\*/g, ".*").replace(/\?/g, ".") + "$", "i");
  const found = [];
  let scanned = 0;
  const visit = (files) => {
    while (files.hasNext() && scanned < MAX_SCAN) {
      const f = files.next();
      scanned++;
      const kb = f.getSize() / 1024;
      if (kb >= MIN_KB && re.test(f.getName())) found.push({ kb: kb, name: f.getName(), url: f.getUrl() });
    }
  };
  if (!ROOT || ROOT === ".") {
    visit(DriveApp.getFiles());
  } else {
    const queue = [DriveApp.getFolderById(ROOT)];
    while (queue.length && scanned < MAX_SCAN) {
      const folder = queue.shift();
      scanned++;
      visit(folder.getFiles());
      const subs = folder.getFolders();
      while (subs.hasNext() && scanned + queue.length < MAX_SCAN) queue.push(subs.next());
    }
  }
  found.sort((a, b) => b.kb - a.kb);
  console.log("matched " + found.length + " of " + scanned + " files and folders scanned" + (scanned >= MAX_SCAN ? " (scan limit reached)" : ""));
  found.slice(0, LIMIT).forEach((f) => console.log(f.kb.toFixed(1).padStart(10) + " KB  " + f.name + "  " + f.url));
  return found.slice(0, LIMIT);
}
