{
  "id": "abl-csv-summary",
  "lang": "abl",
  "family": "csv-summary",
  "desc": "OpenEdge ABL: summarize a CSV file (rows, columns, numeric min/max/mean per column)",
  "tags": [
    "csv",
    "summary",
    "stats",
    "describe",
    "table",
    "data",
    "columns",
    "analyze",
    "abl",
    "openedge",
    "progress",
    "4gl"
  ],
  "untested": true,
  "vars": {
    "path": {
      "default": "data.csv"
    },
    "delimiter": {
      "default": ","
    }
  }
}
---
DEFINE VARIABLE cLine  AS CHARACTER NO-UNDO.
DEFINE VARIABLE cHead  AS CHARACTER NO-UNDO.
DEFINE VARIABLE cDelim AS CHARACTER NO-UNDO.
DEFINE VARIABLE cVal   AS CHARACTER NO-UNDO.
DEFINE VARIABLE dVal   AS DECIMAL   NO-UNDO.
DEFINE VARIABLE iCols  AS INTEGER   NO-UNDO.
DEFINE VARIABLE iRows  AS INTEGER   NO-UNDO.
DEFINE VARIABLE i      AS INTEGER   NO-UNDO.
DEFINE VARIABLE iCount AS INTEGER   NO-UNDO EXTENT 100.
DEFINE VARIABLE iNum   AS INTEGER   NO-UNDO EXTENT 100.
DEFINE VARIABLE dMin   AS DECIMAL   NO-UNDO EXTENT 100.
DEFINE VARIABLE dMax   AS DECIMAL   NO-UNDO EXTENT 100.
DEFINE VARIABLE dSum   AS DECIMAL   NO-UNDO EXTENT 100.

cDelim = {{delimiter|q}}.
INPUT FROM VALUE({{path|q}}).
REPEAT:
    IMPORT UNFORMATTED cLine.
    IF TRIM(cLine) = "" THEN NEXT.
    IF cHead = "" THEN DO:
        ASSIGN cHead = cLine
               iCols = MINIMUM(NUM-ENTRIES(cLine, cDelim), 100).
        NEXT.
    END.
    iRows = iRows + 1.
    DO i = 1 TO MINIMUM(iCols, NUM-ENTRIES(cLine, cDelim)):
        cVal = TRIM(ENTRY(i, cLine, cDelim)).
        IF cVal = "" THEN NEXT.
        iCount[i] = iCount[i] + 1.
        dVal = DECIMAL(cVal) NO-ERROR.
        IF NOT ERROR-STATUS:ERROR THEN DO:
            IF iNum[i] = 0 THEN ASSIGN dMin[i] = dVal dMax[i] = dVal.
            ASSIGN iNum[i] = iNum[i] + 1
                   dMin[i] = MINIMUM(dMin[i], dVal)
                   dMax[i] = MAXIMUM(dMax[i], dVal)
                   dSum[i] = dSum[i] + dVal.
        END.
    END.
END.
INPUT CLOSE.

PUT UNFORMATTED "rows: " iRows SKIP "columns (" iCols "): " REPLACE(cHead, cDelim, ", ") SKIP.
DO i = 1 TO iCols:
    IF iCount[i] > 0 AND iNum[i] = iCount[i] THEN
        PUT UNFORMATTED "  " ENTRY(i, cHead, cDelim) ": numeric min=" dMin[i] " max=" dMax[i]
            " mean=" ROUND(dSum[i] / iNum[i], 3) SKIP.
    ELSE
        PUT UNFORMATTED "  " ENTRY(i, cHead, cDelim) ": text n=" iCount[i] SKIP.
END.
