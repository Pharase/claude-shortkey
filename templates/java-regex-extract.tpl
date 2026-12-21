{
  "id": "java-regex-extract",
  "lang": "java",
  "family": "regex-extract",
  "desc": "Java: extract regex matches (default: emails) from a file with counts",
  "tags": [
    "regex",
    "extract",
    "match",
    "pattern",
    "email",
    "url",
    "text",
    "parse",
    "log"
  ],
  "vars": {
    "path": {
      "default": "input.txt"
    },
    "pattern": {
      "default": "[\\w.+-]+@[\\w-]+\\.[\\w.]+"
    },
    "limit": {
      "default": 50,
      "type": "int"
    }
  }
}
---
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.*;
import java.util.regex.Pattern;

class Main {
    public static void main(String[] args) throws Exception {
        var m = Pattern.compile({{pattern|q}}).matcher(Files.readString(Path.of({{path|q}})));
        Map<String, Integer> counts = new HashMap<>();
        int total = 0;
        while (m.find()) { counts.merge(m.group(), 1, Integer::sum); total++; }
        System.out.println(total + " matches, " + counts.size() + " unique");
        counts.entrySet().stream()
                .sorted(Map.Entry.<String, Integer>comparingByValue().reversed().thenComparing(Map.Entry.comparingByKey()))
                .limit({{limit}}).forEach(e -> System.out.printf("%5d  %s%n", e.getValue(), e.getKey()));
    }
}
