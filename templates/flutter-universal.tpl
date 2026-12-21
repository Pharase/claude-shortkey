{
  "id": "flutter-universal",
  "lang": "flutter",
  "desc": "Flutter universal skeleton: Material 3 app shell with title and color; you write only the home screen body widget",
  "tags": [
    "universal",
    "skeleton",
    "boilerplate",
    "main",
    "program",
    "starter",
    "generic",
    "flutter",
    "app",
    "screen"
  ],
  "family": "universal",
  "universal": true,
  "untested": true,
  "vars": {
    "title": {
      "default": "My App"
    },
    "seed_color": {
      "default": "6750A4",
      "desc": "hex RGB"
    },
    "imports": {
      "default": "",
      "desc": "extra imports"
    },
    "helpers": {
      "default": "",
      "desc": "extra widgets/classes"
    },
    "body": {
      "default": "const Center(child: Text('Hello'))",
      "desc": "a widget expression for the screen body"
    }
  }
}
---
import 'package:flutter/material.dart';
{{imports}}

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: {{title|q}},
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Color(int.parse('FF' + {{seed_color|q}}, radix: 16))),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    // BODY: write only the core logic here. In scope: a single widget expression, e.g. const Center(child: Text('Hi')); context is available; put extra widgets in helpers.
    // VARS: body (required), imports and helpers (optional). Everything else stays as is.
    // RETURNS: the widget shown under the app bar.
    return Scaffold(
      appBar: AppBar(title: Text({{title|q}})),
      body: {{body|indent6}},
    );
  }
}

{{helpers}}
