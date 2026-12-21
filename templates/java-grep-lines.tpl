{
  "id": "java-grep-lines",
  "lang": "java",
  "family": "grep-lines",
  "desc": "Java: print lines of a file matching a regex with line numbers",
  "tags": [
    "grep",
    "search",
    "lines",
    "filter",
    "file",
    "log",
    "find",
    "text",
    "match",
    "regex"
  ],
  "vars": {
    "path": {
      "default": "input.txt"
    },
    "pattern": {
      "default": "error"
    },
    "ignore_case": {
      "default": 1,
      "type": "int"
    },
    "limit": {
      "default": 100,
      "type": "int"
    }
  }
}
---
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import java.util.regex.Pattern;

class Main {
    public static void main(String[] args) throws Exception {
        Pattern p = Pattern.compile({{pattern|q}}, {{ignore_case}} == 1 ? Pattern.CASE_INSENSITIVE : 0);
        List<String> lines = Files.readAllLines(Path.of({{path|q}}));
        StringBuilder sb = new StringBuilder();
        int hits = 0;
        for (int i = 0; i < lines.size(); i++) {
            if (p.matcher(lines.get(i)).find() && hits++ < {{limit}}) sb.append(String.format("%6d: %s%n", i + 1, lines.get(i)));
        }
        System.out.println(hits + " matching lines of " + lines.size());
        System.out.print(sb);
    }
}
