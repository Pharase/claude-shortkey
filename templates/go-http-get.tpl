{
  "id": "go-http-get",
  "lang": "go",
  "family": "http-get",
  "desc": "Go: HTTP GET a URL and print status and body",
  "tags": ["http", "get", "fetch", "request", "url", "api", "golang", "web"],
  "vars": {
    "url": {"default": "https://httpbin.org/get"},
    "timeout_sec": {"default": 10, "type": "int"},
    "max_bytes": {"default": 2000, "type": "int"}
  }
}
---
package main

import (
	"fmt"
	"io"
	"net/http"
	"os"
	"time"
)

func main() {
	client := &http.Client{Timeout: {{timeout_sec}} * time.Second}
	resp, err := client.Get({{url|q}})
	if err != nil {
		fmt.Fprintln(os.Stderr, "error:", err)
		os.Exit(1)
	}
	defer resp.Body.Close()
	body, _ := io.ReadAll(io.LimitReader(resp.Body, {{max_bytes}}))
	fmt.Println("status:", resp.Status, "|", resp.Header.Get("Content-Type"))
	fmt.Println(string(body))
}
