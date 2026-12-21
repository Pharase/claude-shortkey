{
  "id": "r-http-get",
  "lang": "r",
  "family": "http-get",
  "desc": "R (base): HTTP GET a URL; print status and body",
  "tags": [
    "http",
    "get",
    "fetch",
    "request",
    "url",
    "api",
    "download",
    "web",
    "r"
  ],
  "vars": {
    "url": {
      "default": "https://httpbin.org/get"
    },
    "max_chars": {
      "default": 2000,
      "type": "int"
    }
  }
}
---
url <- {{url|q}}
status <- tryCatch(attr(curlGetHeaders(url), "status"), error = function(e) NA)
con <- url(url)
body <- paste(readLines(con, warn = FALSE), collapse = "\n")
close(con)
cat("status:", status, "\n")
max <- {{max_chars}}
cat(if (nchar(body) > max) paste0(substr(body, 1, max), "\n...[truncated]") else body, "\n")
