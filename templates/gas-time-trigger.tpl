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
  if (![1, 2, 4, 6, 8, 12, 24].includes(EVERY_HOURS)) throw new Error("EVERY_HOURS must be 1, 2, 4, 6, 8, 12 or 24");
  if (EVERY_HOURS === 24 && !(AT_HOUR >= 0 && AT_HOUR <= 23)) throw new Error("AT_HOUR must be 0-23");
  const lock = LockService.getScriptLock();
  lock.waitLock(10000);
  try {
    // Create the new trigger first, then remove the old ones, so a failure never leaves the function unscheduled.
    const builder = ScriptApp.newTrigger(FUNCTION_NAME).timeBased();
    const created = EVERY_HOURS === 24 ? builder.everyDays(1).atHour(AT_HOUR).create()
      : builder.everyHours(EVERY_HOURS).create();
    const removed = removeTriggers_(created.getUniqueId());
    console.log("installed: " + FUNCTION_NAME + (EVERY_HOURS === 24
      ? " daily around " + AT_HOUR + ":00 (" + Session.getScriptTimeZone() + ")"
      : " every " + EVERY_HOURS + " hour(s)") + "; replaced " + removed + " old trigger(s)");
  } finally {
    lock.releaseLock();
  }
}

function removeTriggers() {
  console.log("removed " + removeTriggers_(null) + " trigger(s) for " + FUNCTION_NAME);
}

function removeTriggers_(keepId) {
  const old = ScriptApp.getProjectTriggers()
    .filter((t) => t.getHandlerFunction() === FUNCTION_NAME && t.getUniqueId() !== keepId);
  old.forEach((t) => ScriptApp.deleteTrigger(t));
  return old.length;
}
