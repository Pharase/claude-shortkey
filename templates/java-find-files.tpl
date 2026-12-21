{
  "id": "java-find-files",
  "lang": "java",
  "family": "find-files",
  "desc": "Java: find files by extension and minimum size, largest first",
  "tags": [
    "find",
    "files",
    "search",
    "size",
    "large",
    "walk",
    "directory",
    "folder",
    "list"
  ],
  "vars": {
    "root": {
      "default": "."
    },
    "ext": {
      "default": "",
      "desc": "e.g. log; empty = all"
    },
    "min_kb": {
      "default": 0,
      "type": "int"
    },
    "limit": {
      "default": 20,
      "type": "int"
    }
  }
}
---
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Comparator;
import java.util.List;

class Main {
    public static void main(String[] args) throws Exception {
        String ext = {{ext|q}}.replaceFirst("^\\.", "");
        long min = {{min_kb}} * 1024L;
        List<Path> hits;
        try (var s = Files.walk(Path.of({{root|q}}))) {
            hits = s.filter(Files::isRegularFile)
                    .filter(p -> ext.isEmpty() || p.getFileName().toString().endsWith("." + ext))
                    .filter(p -> p.toFile().length() >= min)
                    .sorted(Comparator.comparingLong((Path p) -> p.toFile().length()).reversed())
                    .toList();
        }
        System.out.println(hits.size() + " files");
        hits.stream().limit({{limit}}).forEach(p -> System.out.printf("%10.1f KB  %s%n", p.toFile().length() / 1024.0, p));
    }
}
