{
  "id": "abl-db-report",
  "lang": "abl",
  "family": "db-report",
  "desc": "OpenEdge ABL: dynamic query on any database table (CREATE BUFFER/QUERY) and print chosen fields",
  "tags": [
    "database",
    "db",
    "query",
    "table",
    "report",
    "select",
    "dynamic",
    "buffer",
    "abl",
    "openedge",
    "progress",
    "4gl"
  ],
  "untested": true,
  "vars": {
    "connect": {
      "default": "",
      "desc": "CONNECT parameters, e.g. -db sports2020 -H localhost -S 20000; empty = already connected"
    },
    "table": {
      "default": "Customer"
    },
    "fields": {
      "default": "CustNum,Name,City"
    },
    "where": {
      "default": "WHERE Balance > 0",
      "desc": "added after FOR EACH <table> NO-LOCK"
    },
    "limit": {
      "default": 20,
      "type": "int"
    }
  }
}
---
BLOCK-LEVEL ON ERROR UNDO, THROW.

DEFINE VARIABLE hBuf    AS HANDLE    NO-UNDO.
DEFINE VARIABLE hQry    AS HANDLE    NO-UNDO.
DEFINE VARIABLE cFields AS CHARACTER NO-UNDO.
DEFINE VARIABLE cOut    AS CHARACTER NO-UNDO.
DEFINE VARIABLE iRows   AS INTEGER   NO-UNDO.
DEFINE VARIABLE i       AS INTEGER   NO-UNDO.

IF {{connect|q}} <> "" THEN CONNECT VALUE({{connect|q}}).
cFields = {{fields|q}}.

CREATE BUFFER hBuf FOR TABLE {{table|q}}.
CREATE QUERY hQry.
hQry:SET-BUFFERS(hBuf).
hQry:QUERY-PREPARE("FOR EACH " + {{table|q}} + " NO-LOCK " + {{where|q}}).
hQry:QUERY-OPEN().

PUT UNFORMATTED REPLACE(cFields, ",", " | ") SKIP.
REPEAT WHILE hQry:GET-NEXT() AND iRows < {{limit}}:
    ASSIGN iRows = iRows + 1
           cOut  = "".
    DO i = 1 TO NUM-ENTRIES(cFields):
        cOut = cOut + (IF i > 1 THEN " | " ELSE "")
             + STRING(hBuf:BUFFER-FIELD(ENTRY(i, cFields)):BUFFER-VALUE).
    END.
    PUT UNFORMATTED cOut SKIP.
END.
PUT UNFORMATTED "(" iRows " rows)" SKIP.

FINALLY:
    IF VALID-HANDLE(hQry) THEN DO:
        hQry:QUERY-CLOSE().
        DELETE OBJECT hQry.
    END.
    IF VALID-HANDLE(hBuf) THEN DELETE OBJECT hBuf.
END FINALLY.
