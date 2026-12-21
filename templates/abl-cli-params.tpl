{
  "id": "abl-cli-params",
  "lang": "abl",
  "family": "cli-skeleton",
  "desc": "OpenEdge ABL: batch program skeleton that reads key=value options from -param (SESSION:PARAMETER)",
  "tags": [
    "cli",
    "command",
    "line",
    "args",
    "arguments",
    "skeleton",
    "boilerplate",
    "options",
    "param",
    "batch",
    "session",
    "parameter",
    "abl",
    "openedge",
    "progress",
    "4gl"
  ],
  "run_args": [
    "-param",
    "help"
  ],
  "untested": true,
  "vars": {
    "name": {
      "default": "mytool"
    },
    "description": {
      "default": "Process an input file."
    }
  }
}
---
/* Run: _progres -b -p thisfile.p -param "input=data.txt,output=out.txt,verbose=yes" */
DEFINE VARIABLE cParams  AS CHARACTER NO-UNDO.
DEFINE VARIABLE cEntry   AS CHARACTER NO-UNDO.
DEFINE VARIABLE cInput   AS CHARACTER NO-UNDO.
DEFINE VARIABLE cOutput  AS CHARACTER NO-UNDO.
DEFINE VARIABLE lVerbose AS LOGICAL   NO-UNDO.
DEFINE VARIABLE cLine    AS CHARACTER NO-UNDO.
DEFINE VARIABLE i        AS INTEGER   NO-UNDO.

cParams = SESSION:PARAMETER.
DO i = 1 TO NUM-ENTRIES(cParams):
    cEntry = ENTRY(i, cParams).
    CASE ENTRY(1, cEntry, "="):
        WHEN "input"   THEN cInput   = ENTRY(2, cEntry, "=").
        WHEN "output"  THEN cOutput  = ENTRY(2, cEntry, "=").
        WHEN "verbose" THEN lVerbose = LOOKUP(ENTRY(2, cEntry, "="), "yes,true,1") > 0.
    END CASE.
END.

IF cInput = "" OR LOOKUP("help", cParams) > 0 THEN DO:
    PUT UNFORMATTED "usage: " {{name|q}} " -param ~"input=FILE[,output=FILE][,verbose=yes]~"" SKIP
                    {{description|q}} SKIP.
    QUIT.
END.

INPUT FROM VALUE(cInput).
IF cOutput <> "" THEN OUTPUT TO VALUE(cOutput).
REPEAT:
    IMPORT UNFORMATTED cLine.
    PUT UNFORMATTED cLine SKIP.   /* TODO: transform */
END.
INPUT CLOSE.
IF cOutput <> "" THEN DO:
    OUTPUT CLOSE.
    IF lVerbose THEN PUT UNFORMATTED "wrote " cOutput SKIP.
END.
