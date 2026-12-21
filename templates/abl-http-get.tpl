{
  "id": "abl-http-get",
  "lang": "abl",
  "family": "http-get",
  "desc": "OpenEdge ABL: HTTP GET a URL with OpenEdge.Net (ClientBuilder/RequestBuilder); print status and JSON/body",
  "tags": [
    "http",
    "get",
    "fetch",
    "request",
    "url",
    "api",
    "download",
    "web",
    "abl",
    "openedge",
    "progress",
    "4gl"
  ],
  "untested": true,
  "vars": {
    "url": {
      "default": "http://httpbin.org/get",
      "desc": "https also works once SSL certificates are set up"
    },
    "max_chars": {
      "default": 2000,
      "type": "int"
    }
  }
}
---
/* Uses the OpenEdge.Net library that ships with OpenEdge 11.5+. */
USING OpenEdge.Net.HTTP.*.
USING Progress.Json.ObjectModel.*.

BLOCK-LEVEL ON ERROR UNDO, THROW.

DEFINE VARIABLE oClient   AS IHttpClient   NO-UNDO.
DEFINE VARIABLE oRequest  AS IHttpRequest  NO-UNDO.
DEFINE VARIABLE oResponse AS IHttpResponse NO-UNDO.
DEFINE VARIABLE lcBody    AS LONGCHAR      NO-UNDO.

oClient   = ClientBuilder:Build():Client.
oRequest  = RequestBuilder:Get({{url|q}}):Request.
oResponse = oClient:Execute(oRequest).

PUT UNFORMATTED "status: " oResponse:StatusCode SKIP.

IF TYPE-OF(oResponse:Entity, JsonObject) THEN
    CAST(oResponse:Entity, JsonObject):Write(INPUT-OUTPUT lcBody, TRUE).
ELSE IF TYPE-OF(oResponse:Entity, JsonArray) THEN
    CAST(oResponse:Entity, JsonArray):Write(INPUT-OUTPUT lcBody, TRUE).
ELSE IF TYPE-OF(oResponse:Entity, OpenEdge.Core.String) THEN
    lcBody = CAST(oResponse:Entity, OpenEdge.Core.String):Value.

PUT UNFORMATTED STRING(SUBSTRING(lcBody, 1, {{max_chars}})) SKIP.
IF LENGTH(lcBody) > {{max_chars}} THEN PUT UNFORMATTED "...[truncated]" SKIP.
