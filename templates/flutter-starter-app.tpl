{
  "id": "flutter-starter-app",
  "lang": "flutter",
  "family": "starter-app",
  "desc": "Flutter: Material 3 starter app with an app bar, counter and floating action button",
  "tags": [
    "flutter",
    "app",
    "ui",
    "widget",
    "screen",
    "mobile",
    "material",
    "dart",
    "starter",
    "counter",
    "boilerplate"
  ],
  "untested": true,
  "vars": {
    "title": {
      "default": "My App"
    },
    "seed_color": {
      "default": "6750A4",
      "desc": "hex RGB for the color scheme"
    }
  }
}
---
import 'package:flutter/material.dart';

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

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _count = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text({{title|q}})),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('You pressed the button this many times:'),
            Text('$_count', style: Theme.of(context).textTheme.headlineMedium),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => setState(() => _count++),
        tooltip: 'Add',
        child: const Icon(Icons.add),
      ),
    );
  }
}
