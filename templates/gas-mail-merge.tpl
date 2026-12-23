{
  "id": "gas-mail-merge",
  "lang": "appsscript",
  "desc": "Apps Script mail merge: send one email per Google Sheets row with {column} placeholders; dry run by default",
  "tags": ["email", "mail", "merge", "send", "gmail", "sheets", "bulk", "personalized"],
  "untested": true,
  "entry": "main",
  "vars": {
    "spreadsheet_id": {"default": "", "desc": "empty = the spreadsheet this script is bound to"},
    "sheet": {"default": "Recipients", "desc": "first row is the header"},
    "email_column": {"default": "email"},
    "subject": {"default": "Hello {name}", "desc": "{column} is replaced by that row's value"},
    "body": {"default": "Hi {name},\n\nThis is a test.\n", "desc": "plain text; {column} placeholders"},
    "sent_column": {"default": "sent", "desc": "column that records when a row was sent; filled rows are skipped"},
    "dry_run": {"default": true, "desc": "true = only log what would be sent"}
  }
}
---
// Run main() with DRY_RUN true first and check the log. Then set it to false to send.
// Don't sort, insert or delete rows while it runs: a row whose email changed under it is skipped, not sent.
// Each send is logged and marked at once; if a run stops between the two, the log shows who already got it.
const SPREADSHEET_ID = {{spreadsheet_id|q}};
const SHEET = {{sheet|q}};
const EMAIL_COLUMN = {{email_column|q}};
const SUBJECT = {{subject|q}};
const BODY = {{body|q}};
const SENT_COLUMN = {{sent_column|q}};
const DRY_RUN = {{dry_run|json}};

function main() {
  const lock = LockService.getScriptLock();   // one merge at a time, so no row is sent twice
  if (!lock.tryLock(30000)) throw new Error("another mail merge is running");
  try {
    return merge_();
  } finally {
    lock.releaseLock();
  }
}

function merge_() {
  const ss = SPREADSHEET_ID ? SpreadsheetApp.openById(SPREADSHEET_ID) : SpreadsheetApp.getActiveSpreadsheet();
  const sh = ss && ss.getSheetByName(SHEET);
  if (!sh) throw new Error("no sheet named " + SHEET);
  const values = sh.getDataRange().getValues();
  const header = values[0].map(String);
  const emailCol = header.indexOf(EMAIL_COLUMN);
  if (emailCol < 0) throw new Error("no column named " + EMAIL_COLUMN);
  let sentCol = header.indexOf(SENT_COLUMN);
  if (sentCol < 0 && !DRY_RUN) {
    sentCol = header.length;
    sh.getRange(1, sentCol + 1).setValue(SENT_COLUMN);
  }
  const fill = (text, row) => text.replace(/\{([^{}]+)\}/g, (m, key) => {
    const i = header.indexOf(key.trim());
    return i < 0 ? m : String(row[i]);
  });
  let count = 0;
  for (let r = 1; r < values.length; r++) {
    const row = values[r];
    const to = String(row[emailCol] || "").trim();
    if (!to || (sentCol >= 0 && row[sentCol])) continue;
    const subject = fill(SUBJECT, row);
    const body = fill(BODY, row);
    if (DRY_RUN) {
      console.log("[dry run] to " + to + ": " + subject);
    } else {
      if (MailApp.getRemainingDailyQuota() < 1) {
        console.warn("daily email quota reached; stopped at row " + (r + 1));
        break;
      }
      if (String(sh.getRange(r + 1, emailCol + 1).getValue()).trim() !== to) {
        console.warn("row " + (r + 1) + " changed during the run; skipped " + to);
        continue;
      }
      MailApp.sendEmail(to, subject, body);
      console.log("sent to " + to + " (row " + (r + 1) + ")");
      sh.getRange(r + 1, sentCol + 1).setValue(new Date());
      SpreadsheetApp.flush();
    }
    count++;
  }
  console.log((DRY_RUN ? "would send " : "sent ") + count + " email(s)");
  return count;
}
