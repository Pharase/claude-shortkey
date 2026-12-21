{
  "id": "abl-grep-lines",
  "lang": "abl",
  "family": "grep-lines",
  "desc": "OpenEdge ABL: print lines of a text file that contain a string (or MATCHES a pattern) with line numbers",
  "tags": [
    "grep",
    "search",
    "lines",
    "filter",
    "file",
    "log",
    "find",
    "text",
    "match",
    "abl",
    "openedge",
    "progress",
    "4gl"
  ],
  "untested": true,
  "vars": {
    "path": {
      "default": "input.txt"
    },
    "text": {
      "default": "error",
      "desc": "text to find; case-insensitive"
    },
    "use_matches": {
      "default": 0,
      "type": "int",
      "desc": "1 = treat text as a MATCHES pattern (* and .)"
    },
    "limit": {
      "default": 100,
      "type": "int"
    }
  }
}
---
DEFINE VARIABLE cLine  AS CHARACTER NO-UNDO.
DEFINE VARIABLE cText  AS CHARACTER NO-UNDO.
DEFINE VARIABLE iLine  AS INTEGER   NO-UNDO.
DEFINE VARIABLE iHits  AS INTEGER   NO-UNDO.
DEFINE VARIABLE lMatch AS LOGICAL   NO-UNDO.

cText = {{text|q}}.
INPUT FROM VALUE({{path|q}}).
REPEAT:
    IMPORT UNFORMATTED cLine.
    iLine = iLine + 1.
    lMatch = IF {{use_matches}} = 1 THEN cLine MATCHES cText ELSE INDEX(cLine, cText) > 0.
    IF lMatch THEN DO:
        iHits = iHits + 1.
        IF iHits <= {{limit}} THEN
            PUT UNFORMATTED STRING(iLine, ">>>>>9") ": " cLine SKIP.
    END.
END.
INPUT CLOSE.

PUT UNFORMATTED iHits " matching lines of " iLine SKIP.
