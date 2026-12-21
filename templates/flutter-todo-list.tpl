{
  "id": "flutter-todo-list",
  "lang": "flutter",
  "family": "todo-list",
  "desc": "Flutter: to-do list with add, check off and swipe to delete",
  "tags": [
    "flutter",
    "app",
    "ui",
    "widget",
    "screen",
    "mobile",
    "material",
    "dart",
    "todo",
    "tasks",
    "checklist",
    "list",
    "state"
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
      home: const TodoPage(),
    );
  }
}

class Todo {
  Todo(this.title);
  final String title;
  bool done = false;
}

class TodoPage extends StatefulWidget {
  const TodoPage({super.key});

  @override
  State<TodoPage> createState() => _TodoPageState();
}

class _TodoPageState extends State<TodoPage> {
  final _todos = <Todo>[];
  final _input = TextEditingController();

  void _add() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    setState(() => _todos.add(Todo(text)));
    _input.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text({{title|q}})),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    decoration: const InputDecoration(hintText: 'New task'),
                    onSubmitted: (_) => _add(),
                  ),
                ),
                IconButton(icon: const Icon(Icons.add), onPressed: _add),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _todos.length,
              itemBuilder: (_, i) {
                final t = _todos[i];
                return Dismissible(
                  key: ObjectKey(t),
                  background: Container(color: Colors.red),
                  onDismissed: (_) => setState(() => _todos.removeAt(i)),
                  child: CheckboxListTile(
                    value: t.done,
                    title: Text(t.title, style: TextStyle(decoration: t.done ? TextDecoration.lineThrough : null)),
                    onChanged: (v) => setState(() => t.done = v ?? false),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
