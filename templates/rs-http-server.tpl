{
  "id": "rs-http-server",
  "lang": "rust",
  "family": "http-server",
  "desc": "Rust (std only): JSON HTTP API server with /health and in-memory GET/POST collection",
  "tags": [
    "http",
    "server",
    "api",
    "rest",
    "json",
    "endpoint",
    "backend",
    "serve"
  ],
  "autorun": false,
  "vars": {
    "port": {
      "default": 8080,
      "type": "int"
    },
    "resource": {
      "default": "items"
    }
  }
}
---
use std::io::{BufRead, BufReader, Read, Write};
use std::net::TcpListener;

fn main() {
    let port: u16 = {{port}};
    let resource = format!("/{}", {{resource|q}});
    let listener = TcpListener::bind(("127.0.0.1", port)).expect("bind failed");
    println!("listening on http://localhost:{} (GET /health, GET/POST {})", port, resource);
    let mut store: Vec<String> = Vec::new();
    for stream in listener.incoming().flatten() {
        let mut reader = BufReader::new(stream.try_clone().expect("clone"));
        let mut first = String::new();
        if reader.read_line(&mut first).is_err() { continue; }
        let parts: Vec<&str> = first.split_whitespace().collect();
        let method = parts.first().copied().unwrap_or("");
        let path = parts.get(1).copied().unwrap_or("");
        let mut len = 0usize;
        loop {
            let mut line = String::new();
            if reader.read_line(&mut line).unwrap_or(0) == 0 || line == "\r\n" { break; }
            if let Some((k, v)) = line.split_once(':') {
                if k.eq_ignore_ascii_case("content-length") { len = v.trim().parse().unwrap_or(0); }
            }
        }
        let mut body = vec![0u8; len];
        let _ = reader.read_exact(&mut body);
        let body = String::from_utf8_lossy(&body).trim().to_string();
        let (code, out) = if path == "/health" {
            (200, r#"{"ok":true}"#.to_string())
        } else if path != resource {
            (404, r#"{"error":"not found"}"#.to_string())
        } else if method == "GET" {
            (200, format!("[{}]", store.join(",")))
        } else if method == "POST" && body.starts_with('{') && body.ends_with('}') {
            let inner = body[1..body.len() - 1].trim();
            let item = format!(r#"{{"id":{}{}{}}}"#, store.len() + 1, if inner.is_empty() { "" } else { "," }, inner);
            store.push(item.clone());
            (201, item)
        } else if method == "POST" {
            (400, r#"{"error":"send a JSON object"}"#.to_string())
        } else {
            (405, r#"{"error":"method not allowed"}"#.to_string())
        };
        let mut s = stream;
        let _ = write!(s, "HTTP/1.1 {} X\r\nContent-Type: application/json\r\nContent-Length: {}\r\nConnection: close\r\n\r\n{}", code, out.len(), out);
    }
}
