{
  "id": "gas-gmail-search",
  "lang": "appsscript",
  "desc": "Apps Script: search Gmail with a query and list date, sender, subject and message count",
  "tags": ["gmail", "email", "mail", "search", "inbox", "threads", "list", "google"],
  "untested": true,
  "entry": "main",
  "vars": {
    "query": {"default": "is:unread newer_than:7d", "desc": "Gmail search syntax"},
    "limit": {"default": 20, "type": "int"}
  }
}
---
// Run main(). Read-only: nothing is marked read, moved or deleted.
const QUERY = {{query|q}};
const LIMIT = {{limit}};

function main() {
  const threads = GmailApp.search(QUERY, 0, LIMIT);
  const tz = Session.getScriptTimeZone();
  const out = threads.map((t) => {
    const first = t.getMessages()[0];
    return {
      date: Utilities.formatDate(t.getLastMessageDate(), tz, "yyyy-MM-dd HH:mm"),
      from: first.getFrom(),
      subject: t.getFirstMessageSubject(),
      messages: t.getMessageCount(),
      url: t.getPermalink(),
    };
  });
  console.log(out.length + " thread(s) for: " + QUERY);
  out.forEach((m) => console.log(m.date + " | " + m.from + " | " + m.subject + " (" + m.messages + ")"));
  return out;
}
