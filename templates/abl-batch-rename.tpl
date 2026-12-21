{
  "id": "abl-batch-rename",
  "lang": "abl",
  "family": "batch-rename",
  "desc": "OpenEdge ABL: batch rename files in a folder by text find/replace with OS-RENAME (dry run by default)",
  "tags": [
    "rename",
    "batch",
    "files",
    "bulk",
    "replace",
    "move",
    "filenames",
    "abl",
    "openedge",
    "progress",
    "4gl"
  ],
  "untested": true,
  "vars": {
    "folder": {
      "default": "."
    },
    "find": {
      "default": " "
    },
    "replace": {
      "default": "_"
    },
    "apply": {
      "default": 0,
      "type": "int",
      "desc": "1 = rename"
    }
  }
}
---
DEFINE VARIABLE cFolder AS CHARACTER NO-UNDO.
DEFINE VARIABLE cFind   AS CHARACTER NO-UNDO.
DEFINE VARIABLE cRepl   AS CHARACTER NO-UNDO.
DEFINE VARIABLE lApply  AS LOGICAL   NO-UNDO.
DEFINE VARIABLE cName   AS CHARACTER NO-UNDO.
DEFINE VARIABLE cFull   AS CHARACTER NO-UNDO.
DEFINE VARIABLE cAttr   AS CHARACTER NO-UNDO.
DEFINE VARIABLE cTo     AS CHARACTER NO-UNDO.
DEFINE VARIABLE iCount  AS INTEGER   NO-UNDO.

ASSIGN cFolder = {{folder|q}}
       cFind   = {{find|q}}
       cRepl   = {{replace|q}}
       lApply  = ({{apply}} = 1).

INPUT FROM OS-DIR(cFolder).
REPEAT:
    IMPORT cName cFull cAttr.
    IF INDEX(cAttr, "F") = 0 OR cFind = "" OR INDEX(cName, cFind) = 0 THEN NEXT.
    cTo = REPLACE(cName, cFind, cRepl).
    FILE-INFO:FILE-NAME = cFolder + "/" + cTo.
    IF FILE-INFO:FULL-PATHNAME <> ? THEN DO:
        PUT UNFORMATTED "SKIP (exists) " cName " -> " cTo SKIP.
        NEXT.
    END.
    PUT UNFORMATTED (IF lApply THEN "RENAMED" ELSE "would rename") ": " cName " -> " cTo SKIP.
    IF lApply THEN OS-RENAME VALUE(cFull) VALUE(cFolder + "/" + cTo).
    iCount = iCount + 1.
END.
INPUT CLOSE.

PUT UNFORMATTED iCount " file(s) " (IF lApply THEN "renamed" ELSE "to rename (dry run; set apply=1)") SKIP.
