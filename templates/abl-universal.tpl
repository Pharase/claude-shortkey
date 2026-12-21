{
  "id": "abl-universal",
  "lang": "abl",
  "desc": "OpenEdge ABL universal skeleton: USING slot, structured error handling, definitions and main block; you write only the body",
  "tags": [
    "universal",
    "skeleton",
    "boilerplate",
    "main",
    "program",
    "starter",
    "generic",
    "abl",
    "openedge",
    "progress"
  ],
  "family": "universal",
  "universal": true,
  "untested": true,
  "vars": {
    "summary": {
      "default": "Universal program"
    },
    "imports": {
      "default": "",
      "desc": "USING statements"
    },
    "definitions": {
      "default": "",
      "desc": "DEFINE VARIABLE / TEMP-TABLE statements"
    },
    "helpers": {
      "default": "",
      "desc": "internal PROCEDURE / FUNCTION blocks"
    },
    "body": {
      "default": "PUT UNFORMATTED \"args: \" SESSION:PARAMETER SKIP.",
      "desc": "main block statements"
    }
  }
}
---
/* {{summary}} */
{{imports}}

BLOCK-LEVEL ON ERROR UNDO, THROW.

{{definitions}}

{{body}}

CATCH eError AS Progress.Lang.Error:
    PUT UNFORMATTED "error: " eError:GetMessage(1) SKIP.
END CATCH.

{{helpers}}
