{
  "id": "gas-time-trigger",
  "lang": "appsscript",
  "desc": "Apps Script: install a time-driven trigger (every N hours, or daily at an hour) for a function; replaces old ones",
  "tags": ["trigger", "schedule", "cron", "timer", "daily", "hourly", "automation", "recurring"],
  "untested": true,
  "entry": "installTrigger",
  "vars": {
    "function_name": {"default": "main", "desc": "the function the trigger runs"},
    "every_hours": {"default": 24, "type": "int", "desc": "1, 2, 4, 6, 8 or 12; 24 = once a day"},
    "at_hour": {"default": 8, "type": "int", "desc": "hour of day (0-23) for daily triggers, script time zone"}
  }
}
---
// Run installTrigger() once from the editor (it asks for permission). Run removeTriggers() to stop.
const FUNCTION_NAME = {{function_name|q}};
const EVERY_HOURS = {{every_hours}};
const AT_HOUR = {{at_hour}};

function installTrigger() {
  removeTriggers();
  const builder = ScriptApp.newTrigger(FUNCTION_NAME).timeBased();
  if (EVERY_HOURS >= 24) {
    builder.everyDays(1).atHour(AT_HOUR).create();
    console.log("installed: " + FUNCTION_NAME + " daily around " + AT_HOUR + ":00 (" + Session.getScriptTimeZone() + ")");
  } else {
    builder.everyHours(EVERY_HOURS).create();
    console.log("installed: " + FUNCTION_NAME + " every " + EVERY_HOURS + " hour(s)");
  }
}

function removeTriggers() {
  const old = ScriptApp.getProjectTriggers().filter((t) => t.getHandlerFunction() === FUNCTION_NAME);
  old.forEach((t) => ScriptApp.deleteTrigger(t));
  console.log("removed " + old.length + " trigger(s) for " + FUNCTION_NAME);
}
