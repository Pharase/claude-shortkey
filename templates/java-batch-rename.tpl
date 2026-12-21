{
  "id": "java-batch-rename",
  "lang": "java",
  "family": "batch-rename",
  "desc": "Java: batch rename files in a folder by text find/replace (dry run by default)",
  "tags": [
    "rename",
    "batch",
    "files",
    "bulk",
    "replace",
    "move",
    "filenames"
  ],
  "vars": {
    "folder": {
      "default": "."
    },
    "find": {
      "default": " "
    },
    "replace": {
      "default": "_"
    },
    "apply": {
      "default": 0,
      "type": "int",
      "desc": "1 = rename"
    }
  }
}
---
import java.io.File;
import java.util.Arrays;

class Main {
    public static void main(String[] args) {
        File dir = new File({{folder|q}});
        String find = {{find|q}}, repl = {{replace|q}};
        boolean apply = {{apply}} == 1;
        File[] files = dir.listFiles(File::isFile);
        if (files == null) { System.err.println("cannot read folder"); System.exit(1); }
        Arrays.sort(files);
        int n = 0;
        for (File f : files) {
            if (!f.getName().contains(find)) continue;
            File to = new File(dir, f.getName().replace(find, repl));
            if (to.exists()) { System.out.println("SKIP (exists) " + f.getName() + " -> " + to.getName()); continue; }
            System.out.println((apply ? "RENAMED" : "would rename") + ": " + f.getName() + " -> " + to.getName());
            if (apply && !f.renameTo(to)) System.err.println("failed: " + f);
            n++;
        }
        System.out.println(n + " file(s) " + (apply ? "renamed" : "to rename (dry run; set apply=1)"));
    }
}
