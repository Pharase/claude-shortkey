{
  "id": "abl-csv-to-json",
  "lang": "abl",
  "family": "csv-to-json",
  "desc": "OpenEdge ABL: convert a CSV file (header row) to a JSON array of objects with JsonArray/JsonObject",
  "tags": [
    "csv",
    "json",
    "convert",
    "export",
    "import",
    "array",
    "abl",
    "openedge"
  ],
  "untested": true,
  "vars": {
    "path": {
      "default": "data.csv"
    },
    "delimiter": {
      "default": ","
    },
    "out": {
      "default": "data_out.json"
    }
  }
}
---
USING Progress.Json.ObjectModel.*.

BLOCK-LEVEL ON ERROR UNDO, THROW.

DEFINE VARIABLE cLine  AS CHARACTER NO-UNDO.
DEFINE VARIABLE cHead  AS CHARACTER NO-UNDO.
DEFINE VARIABLE cDelim AS CHARACTER NO-UNDO.
DEFINE VARIABLE cVal   AS CHARACTER NO-UNDO.
DEFINE VARIABLE dVal   AS DECIMAL   NO-UNDO.
DEFINE VARIABLE i      AS INTEGER   NO-UNDO.
DEFINE VARIABLE oArr   AS JsonArray  NO-UNDO.
DEFINE VARIABLE oRow   AS JsonObject NO-UNDO.

ASSIGN cDelim = {{delimiter|q}}
       oArr   = NEW JsonArray().
INPUT FROM VALUE({{path|q}}).
REPEAT:
    IMPORT UNFORMATTED cLine.
    IF TRIM(cLine) = "" THEN NEXT.
    IF cHead = "" THEN DO:
        cHead = cLine.
        NEXT.
    END.
    oRow = NEW JsonObject().
    DO i = 1 TO NUM-ENTRIES(cHead, cDelim):
        cVal = IF i <= NUM-ENTRIES(cLine, cDelim) THEN TRIM(ENTRY(i, cLine, cDelim)) ELSE "".
        dVal = DECIMAL(cVal) NO-ERROR.
        IF cVal <> "" AND NOT ERROR-STATUS:ERROR THEN oRow:Add(ENTRY(i, cHead, cDelim), dVal).
        ELSE oRow:Add(ENTRY(i, cHead, cDelim), cVal).
    END.
    oArr:Add(oRow).
END.
INPUT CLOSE.

oArr:WriteFile({{out|q}}, TRUE).
PUT UNFORMATTED "wrote " {{out|q}} " (" oArr:Length " rows)" SKIP.
