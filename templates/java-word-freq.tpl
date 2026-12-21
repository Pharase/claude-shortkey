{
  "id": "java-word-freq",
  "lang": "java",
  "family": "word-freq",
  "desc": "Java: word frequency and text stats for a file",
  "tags": [
    "word",
    "frequency",
    "count",
    "text",
    "statistics",
    "words",
    "top"
  ],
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
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.*;
import java.util.stream.Collectors;

class Main {
    public static void main(String[] args) throws Exception {
        String text = Files.readString(Path.of({{path|q}}));
        List<String> words = Arrays.stream(text.toLowerCase().split("[^\\p{L}]+")).filter(w -> !w.isEmpty()).toList();
        Map<String, Long> counts = words.stream().filter(w -> w.length() >= {{min_len}})
                .collect(Collectors.groupingBy(w -> w, Collectors.counting()));
        System.out.printf("chars=%d lines=%d words=%d unique=%d%n", text.length(), text.lines().count(), words.size(), new HashSet<>(words).size());
        counts.entrySet().stream()
                .sorted(Map.Entry.<String, Long>comparingByValue().reversed().thenComparing(Map.Entry.comparingByKey()))
                .limit({{top}}).forEach(e -> System.out.printf("%6d  %s%n", e.getValue(), e.getKey()));
    }
}
