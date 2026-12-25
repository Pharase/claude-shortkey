{
  "id": "gas-calendar-events",
  "lang": "appsscript",
  "desc": "Apps Script: list upcoming Google Calendar events for the next N days, optionally filtered by text",
  "tags": ["calendar", "events", "agenda", "schedule", "upcoming", "meetings", "list", "google"],
  "untested": true,
  "entry": "main",
  "vars": {
    "calendar_id": {"default": "", "desc": "empty = your default calendar"},
    "days": {"default": 7, "type": "int"},
    "search": {"default": "", "desc": "only events matching this text; empty = all"}
  }
}
---
// Run main(). Read-only.
const CALENDAR_ID = {{calendar_id|q}};
const DAYS = {{days}};
const SEARCH = {{search|q}};

function main() {
  const cal = CALENDAR_ID ? CalendarApp.getCalendarById(CALENDAR_ID) : CalendarApp.getDefaultCalendar();
  if (!cal) throw new Error("no calendar with id " + CALENDAR_ID);
  const start = new Date();
  const end = new Date(start.getTime() + DAYS * 24 * 60 * 60 * 1000);
  const events = SEARCH ? cal.getEvents(start, end, { search: SEARCH }) : cal.getEvents(start, end);
  const tz = Session.getScriptTimeZone();
  const fmt = (d, allDay) => Utilities.formatDate(d, tz, allDay ? "yyyy-MM-dd" : "yyyy-MM-dd HH:mm");
  console.log(events.length + " event(s) in the next " + DAYS + " day(s) on " + cal.getName());
  const out = events.map((ev) => {
    const allDay = ev.isAllDayEvent();
    return { start: fmt(ev.getStartTime(), allDay), end: fmt(ev.getEndTime(), allDay), title: ev.getTitle(),
      location: ev.getLocation(), allDay: allDay };
  });
  out.forEach((e) => console.log(e.start + (e.allDay ? " (all day)" : " - " + e.end.slice(11)) + "  " + e.title +
    (e.location ? "  @ " + e.location : "")));
  return out;
}
