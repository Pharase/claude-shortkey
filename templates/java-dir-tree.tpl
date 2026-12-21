{
  "id": "java-dir-tree",
  "lang": "java",
  "family": "dir-tree",
  "desc": "Java: print a folder as a tree up to a depth",
  "tags": [
    "tree",
    "directory",
    "folder",
    "structure",
    "list",
    "walk",
    "dirs"
  ],
  "vars": {
    "root": {
      "default": "."
    },
    "max_depth": {
      "default": 3,
      "type": "int"
    },
    "show_hidden": {
      "default": 0,
      "type": "int"
    }
  }
}
---
import java.io.File;
import java.util.Arrays;

class Main {
    static int count = 0;

    static void walk(File dir, String prefix, int depth) {
        if (depth >= {{max_depth}}) return;
        File[] kids = dir.listFiles(f -> {{show_hidden}} == 1 || !f.getName().startsWith("."));
        if (kids == null) return;
        Arrays.sort(kids);
        for (int i = 0; i < kids.length; i++) {
            boolean last = i == kids.length - 1;
            System.out.println(prefix + (last ? "└── " : "├── ") + kids[i].getName() + (kids[i].isDirectory() ? "/" : ""));
            count++;
            if (kids[i].isDirectory()) walk(kids[i], prefix + (last ? "    " : "│   "), depth + 1);
        }
    }

    public static void main(String[] args) {
        System.out.println({{root|q}});
        walk(new File({{root|q}}), "", 0);
        System.out.println(count + " entries");
    }
}
