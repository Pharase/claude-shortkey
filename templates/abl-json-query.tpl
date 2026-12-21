{
  "id": "abl-json-query",
  "lang": "abl",
  "family": "json-query",
  "desc": "OpenEdge ABL: parse a JSON file (ObjectModelParser) and print the value at a dotted path like items.0.name",
  "tags": [
    "json",
    "query",
    "read",
    "parse",
    "path",
    "extract",
    "jq",
    "value",
    "abl",
    "openedge",
    "progress",
    "4gl"
  ],
  "untested": true,
  "vars": {
    "path": {
      "default": "data.json"
    },
    "query": {
      "default": "items.0.name",
      "desc": "dotted path; array indexes start at 0"
    }
  }
}
---
USING Progress.Json.ObjectModel.*.

BLOCK-LEVEL ON ERROR UNDO, THROW.

DEFINE VARIABLE oParser AS ObjectModelParser NO-UNDO.
DEFINE VARIABLE oNode   AS Progress.Lang.Object NO-UNDO.
DEFINE VARIABLE oObj    AS JsonObject NO-UNDO.
DEFINE VARIABLE oArr    AS JsonArray  NO-UNDO.
DEFINE VARIABLE cQuery  AS CHARACTER  NO-UNDO.
DEFINE VARIABLE cKey    AS CHARACTER  NO-UNDO.
DEFINE VARIABLE iIdx    AS INTEGER    NO-UNDO.
DEFINE VARIABLE iType   AS INTEGER    NO-UNDO.
DEFINE VARIABLE i       AS INTEGER    NO-UNDO.
DEFINE VARIABLE lLast   AS LOGICAL    NO-UNDO.
DEFINE VARIABLE lcOut   AS LONGCHAR   NO-UNDO.
DEFINE VARIABLE lDone   AS LOGICAL    NO-UNDO.

oParser = NEW ObjectModelParser().
oNode   = oParser:ParseFile({{path|q}}).
cQuery  = {{query|q}}.

DO i = 1 TO NUM-ENTRIES(cQuery, "."):
    ASSIGN cKey  = ENTRY(i, cQuery, ".")
           lLast = (i = NUM-ENTRIES(cQuery, ".")).
    IF TYPE-OF(oNode, JsonObject) THEN DO:
        oObj  = CAST(oNode, JsonObject).
        iType = oObj:GetType(cKey).
        IF iType = JsonDataType:OBJECT THEN oNode = oObj:GetJsonObject(cKey).
        ELSE IF iType = JsonDataType:ARRAY THEN oNode = oObj:GetJsonArray(cKey).
        ELSE IF lLast THEN ASSIGN lcOut = oObj:GetJsonText(cKey) lDone = TRUE.
        ELSE UNDO, THROW NEW Progress.Lang.AppError("'" + cKey + "' is not an object or array", 1).
    END.
    ELSE DO:
        ASSIGN oArr  = CAST(oNode, JsonArray)
               iIdx  = INTEGER(cKey) + 1      /* JsonArray is 1-based */
               iType = oArr:GetType(iIdx).
        IF iType = JsonDataType:OBJECT THEN oNode = oArr:GetJsonObject(iIdx).
        ELSE IF iType = JsonDataType:ARRAY THEN oNode = oArr:GetJsonArray(iIdx).
        ELSE IF lLast THEN ASSIGN lcOut = oArr:GetJsonText(iIdx) lDone = TRUE.
        ELSE UNDO, THROW NEW Progress.Lang.AppError("index " + cKey + " is not an object or array", 1).
    END.
END.

IF NOT lDone THEN DO:
    IF TYPE-OF(oNode, JsonObject) THEN CAST(oNode, JsonObject):Write(INPUT-OUTPUT lcOut, TRUE).
    ELSE CAST(oNode, JsonArray):Write(INPUT-OUTPUT lcOut, TRUE).
END.
PUT UNFORMATTED STRING(lcOut) SKIP.
