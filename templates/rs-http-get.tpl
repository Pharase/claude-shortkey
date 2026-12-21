{
  "id": "rs-http-get",
  "lang": "rust",
  "family": "http-get",
  "desc": "Rust (std only): HTTP GET an http:// URL over TcpStream; print status and body",
  "tags": [
    "http",
    "get",
    "fetch",
    "request",
    "url",
    "api",
    "download",
    "web",
    "rust"
  ],
  "vars": {
    "url": {
      "default": "http://httpbin.org/get",
      "desc": "http:// only; https needs a crate"
    },
    "timeout": {
      "default": 10,
      "type": "int"
    },
    "max_chars": {
      "default": 2000,
      "type": "int"
    }
  }
}
---
use std::io::{Read, Write};
use std::net::TcpStream;
use std::time::Duration;

fn main() {
    let url = {{url|q}};
    let Some(rest) = url.strip_prefix("http://") else {
        eprintln!("only http:// URLs work with std; for https add a crate such as ureq");
        std::process::exit(2);
    };
    let (hostport, path) = match rest.find('/') { Some(i) => (&rest[..i], &rest[i..]), None => (rest, "/") };
    let host = hostport.split(':').next().unwrap_or(hostport);
    let addr = if hostport.contains(':') { hostport.to_string() } else { format!("{}:80", hostport) };
    let mut s = TcpStream::connect(&addr).unwrap_or_else(|e| { eprintln!("connect {}: {}", addr, e); std::process::exit(1) });
    s.set_read_timeout(Some(Duration::from_secs({{timeout}}))).ok();
    write!(s, "GET {} HTTP/1.0\r\nHost: {}\r\nUser-Agent: claude-shortkey\r\nConnection: close\r\n\r\n", path, host).unwrap();
    let mut buf = Vec::new();
    s.read_to_end(&mut buf).expect("read failed");
    let text = String::from_utf8_lossy(&buf);
    let (head, body) = text.split_once("\r\n\r\n").unwrap_or((&text, ""));
    println!("status: {}", head.lines().next().unwrap_or(""));
    let shown: String = body.chars().take({{max_chars}}).collect();
    println!("{}{}", shown, if body.chars().count() > {{max_chars}} { "\n...[truncated]" } else { "" });
}
