{
  "id": "gas-doc-from-template",
  "lang": "appsscript",
  "desc": "Apps Script: copy a Google Docs template and fill {placeholders} with values (letters, certificates, reports)",
  "tags": ["docs", "document", "template", "copy", "replace", "placeholder", "generate", "google"],
  "untested": true,
  "entry": "main",
  "vars": {
    "template_id": {"default": "", "desc": "ID of the Google Doc to copy (required to run)"},
    "folder_id": {"default": "", "desc": "Drive folder for the copy; empty = same folder as the template"},
    "name": {"default": "Letter for {name}", "desc": "new document name; {key} placeholders allowed"},
    "values": {"default": {"name": "Ada Lovelace", "date": "2026-01-01"}, "desc": "object: {key} in the doc -> value"}
  }
}
---
// Run main(). The template doc holds placeholders like {name}; the copy gets the values.
const TEMPLATE_ID = {{template_id|q}};
const FOLDER_ID = {{folder_id|q}};
const NAME = {{name|q}};
const VALUES = {{values|json}};

function main() {
  if (!TEMPLATE_ID) throw new Error("set TEMPLATE_ID to the ID of a Google Doc");
  const fill = (text) => text.replace(/\{([^{}]+)\}/g, (m, k) => (k in VALUES ? String(VALUES[k]) : m));
  const pattern = (s) => s.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");   // replaceText takes a regex...
  const literal = (s) => s.replace(/[$\\]/g, "\\$&");                  // ...and treats $ and \ in the value specially
  const template = DriveApp.getFileById(TEMPLATE_ID);
  const folder = FOLDER_ID ? DriveApp.getFolderById(FOLDER_ID) : template.getParents().next();
  const copy = template.makeCopy(fill(NAME), folder);
  try {
    const doc = DocumentApp.openById(copy.getId());
    [doc.getBody(), doc.getHeader(), doc.getFooter()].filter(Boolean).forEach((section) => {
      Object.keys(VALUES).forEach((k) => section.replaceText(pattern("{" + k + "}"), literal(String(VALUES[k]))));
    });
    doc.saveAndClose();
    console.log("created " + doc.getName() + ": " + doc.getUrl());
    return doc.getUrl();
  } catch (e) {
    copy.setTrashed(true);   // don't leave a half-filled copy behind
    throw e;
  }
}
