{
  "id": "java-cli-skeleton",
  "lang": "java",
  "family": "cli-skeleton",
  "desc": "Java: command-line tool skeleton (-o/--output, -v, -h)",
  "tags": [
    "cli",
    "command",
    "line",
    "args",
    "arguments",
    "skeleton",
    "boilerplate",
    "options"
  ],
  "run_args": [
    "--help"
  ],
  "vars": {
    "name": {
      "default": "mytool"
    },
    "description": {
      "default": "Process an input file."
    }
  }
}
---
import java.nio.file.Files;
import java.nio.file.Path;

class Main {
    static void usage() {
        System.out.println("usage: " + {{name|q}} + " [-o OUTPUT] [-v] INPUT\n" + {{description|q}});
        System.exit(0);
    }

    public static void main(String[] args) throws Exception {
        String input = null, output = null;
        boolean verbose = false;
        for (int i = 0; i < args.length; i++) {
            switch (args[i]) {
                case "-h", "--help" -> usage();
                case "-v", "--verbose" -> verbose = true;
                case "-o", "--output" -> output = args[++i];
                default -> input = args[i];
            }
        }
        if (input == null) usage();
        String result = Files.readString(Path.of(input)); // TODO: transform
        if (output != null) {
            Files.writeString(Path.of(output), result);
            if (verbose) System.err.println("wrote " + output);
        } else System.out.print(result);
    }
}
