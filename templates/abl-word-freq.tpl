{
  "id": "abl-word-freq",
  "lang": "abl",
  "family": "word-freq",
  "desc": "OpenEdge ABL: word frequency and text stats for a text file using a temp-table",
  "tags": [
    "word",
    "frequency",
    "count",
    "text",
    "statistics",
    "words",
    "top",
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
    "top": {
      "default": 20,
      "type": "int"
    },
    "min_len": {
      "default": 3,
      "type": "int"
    }
  }
}
---
DEFINE TEMP-TABLE ttWord NO-UNDO
    FIELD cWord  AS CHARACTER
    FIELD iCount AS INTEGER
    INDEX ixWord IS PRIMARY UNIQUE cWord
    INDEX ixCount iCount DESCENDING.

DEFINE VARIABLE cLine  AS CHARACTER NO-UNDO.
DEFINE VARIABLE cWord  AS CHARACTER NO-UNDO.
DEFINE VARIABLE cChar  AS CHARACTER NO-UNDO.
DEFINE VARIABLE i      AS INTEGER   NO-UNDO.
DEFINE VARIABLE iLines AS INTEGER   NO-UNDO.
DEFINE VARIABLE iWords AS INTEGER   NO-UNDO.
DEFINE VARIABLE iChars AS INTEGER   NO-UNDO.
DEFINE VARIABLE iUniq  AS INTEGER   NO-UNDO.
DEFINE VARIABLE iShown AS INTEGER   NO-UNDO.

INPUT FROM VALUE({{path|q}}).
REPEAT:
    IMPORT UNFORMATTED cLine.
    ASSIGN iLines = iLines + 1
           iChars = iChars + LENGTH(cLine).
    DO i = 1 TO LENGTH(cLine) + 1:
        cChar = IF i <= LENGTH(cLine) THEN SUBSTRING(cLine, i, 1) ELSE " ".
        IF ASC(CAPS(cChar)) <> ASC(LC(cChar)) THEN   /* a letter */
            cWord = cWord + LC(cChar).
        ELSE IF cWord <> "" THEN DO:
            iWords = iWords + 1.
            FIND ttWord WHERE ttWord.cWord = cWord NO-ERROR.
            IF NOT AVAILABLE ttWord THEN DO:
                CREATE ttWord.
                ASSIGN ttWord.cWord = cWord
                       iUniq = iUniq + 1.
            END.
            ttWord.iCount = ttWord.iCount + 1.
            cWord = "".
        END.
    END.
END.
INPUT CLOSE.

PUT UNFORMATTED "chars=" iChars " lines=" iLines " words=" iWords " unique=" iUniq SKIP.
FOR EACH ttWord WHERE LENGTH(ttWord.cWord) >= {{min_len}} BY ttWord.iCount DESCENDING BY ttWord.cWord:
    iShown = iShown + 1.
    IF iShown > {{top}} THEN LEAVE.
    PUT UNFORMATTED STRING(ttWord.iCount, ">>>>>9") "  " ttWord.cWord SKIP.
END.
