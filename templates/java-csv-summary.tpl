{
  "id": "java-csv-summary",
  "lang": "java",
  "family": "csv-summary",
  "desc": "Java: summarize a CSV file (rows, columns, numeric min/max/mean)",
  "tags": [
    "csv",
    "summary",
    "stats",
    "describe",
    "table",
    "data",
    "columns",
    "analyze"
  ],
  "vars": {
    "path": {
      "default": "data.csv"
    },
    "delimiter": {
      "default": ","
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
        List<String> lines = Files.readAllLines(Path.of({{path|q}})).stream().filter(l -> !l.isBlank()).toList();
        String d = Pattern.quote({{delimiter|q}});
        String[] head = lines.get(0).split(d, -1);
        List<String[]> rows = lines.subList(1, lines.size()).stream().map(l -> l.split(d, -1)).toList();
        System.out.println("rows: " + rows.size());
        System.out.println("columns (" + head.length + "): " + String.join(", ", head));
        for (int i = 0; i < head.length; i++) {
            final int c = i;
            List<String> vals = rows.stream().filter(r -> r.length > c && !r[c].isEmpty()).map(r -> r[c]).toList();
            try {
                DoubleSummaryStatistics st = vals.stream().mapToDouble(v -> Double.parseDouble(v.trim())).summaryStatistics();
                if (vals.isEmpty()) throw new NumberFormatException();
                System.out.printf("  %s: numeric min=%s max=%s mean=%.3f%n", head[i], st.getMin(), st.getMax(), st.getAverage());
            } catch (NumberFormatException e) {
                System.out.printf("  %s: text unique=%d%n", head[i], new HashSet<>(vals).size());
            }
        }
    }
}
