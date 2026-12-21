{
  "id": "abl-find-files",
  "lang": "abl",
  "family": "find-files",
  "desc": "OpenEdge ABL: find files under a folder (INPUT FROM OS-DIR, recursive) by extension and size, largest first",
  "tags": [
    "find",
    "files",
    "search",
    "size",
    "large",
    "walk",
    "directory",
    "folder",
    "list",
    "abl",
    "openedge",
    "progress",
    "4gl"
  ],
  "untested": true,
  "vars": {
    "root": {
      "default": "."
    },
    "ext": {
      "default": "",
      "desc": "e.g. log; empty = all"
    },
    "min_kb": {
      "default": 0,
      "type": "int"
    },
    "limit": {
      "default": 20,
      "type": "int"
    }
  }
}
---
DEFINE TEMP-TABLE ttFile NO-UNDO
    FIELD cPath AS CHARACTER
    FIELD iSize AS INT64
    INDEX ixSize iSize DESCENDING.

DEFINE VARIABLE iShown AS INTEGER NO-UNDO.
DEFINE VARIABLE iTotal AS INTEGER NO-UNDO.

PROCEDURE walkDir:
    DEFINE INPUT PARAMETER pcDir AS CHARACTER NO-UNDO.
    DEFINE VARIABLE cName AS CHARACTER NO-UNDO.
    DEFINE VARIABLE cFull AS CHARACTER NO-UNDO.
    DEFINE VARIABLE cAttr AS CHARACTER NO-UNDO.
    DEFINE VARIABLE cSubs AS CHARACTER NO-UNDO.
    DEFINE VARIABLE cExt  AS CHARACTER NO-UNDO.
    DEFINE VARIABLE i     AS INTEGER   NO-UNDO.

    cExt = TRIM({{ext|q}}, ".").
    INPUT FROM OS-DIR(pcDir).
    REPEAT:
        IMPORT cName cFull cAttr.
        IF cName = "." OR cName = ".." THEN NEXT.
        IF INDEX(cAttr, "D") > 0 THEN
            cSubs = cSubs + (IF cSubs = "" THEN "" ELSE CHR(1)) + cFull.
        ELSE IF INDEX(cAttr, "F") > 0 AND (cExt = "" OR cName MATCHES ("*." + cExt)) THEN DO:
            FILE-INFO:FILE-NAME = cFull.
            IF FILE-INFO:FILE-SIZE >= {{min_kb}} * 1024 THEN DO:
                CREATE ttFile.
                ASSIGN ttFile.cPath = cFull
                       ttFile.iSize = FILE-INFO:FILE-SIZE.
            END.
        END.
    END.
    INPUT CLOSE.
    /* recurse after closing the input source */
    DO i = 1 TO NUM-ENTRIES(cSubs, CHR(1)):
        RUN walkDir(ENTRY(i, cSubs, CHR(1))).
    END.
END PROCEDURE.

RUN walkDir({{root|q}}).
FOR EACH ttFile:
    iTotal = iTotal + 1.
END.
PUT UNFORMATTED iTotal " files" SKIP.
FOR EACH ttFile BY ttFile.iSize DESCENDING:
    iShown = iShown + 1.
    IF iShown > {{limit}} THEN LEAVE.
    PUT UNFORMATTED STRING(ttFile.iSize / 1024, ">>>,>>>,>>9.9") " KB  " ttFile.cPath SKIP.
END.
