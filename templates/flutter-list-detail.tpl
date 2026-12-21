{
  "id": "flutter-list-detail",
  "lang": "flutter",
  "family": "list-detail",
  "desc": "Flutter: list screen that opens a detail screen for each item (navigation)",
  "tags": [
    "flutter",
    "app",
    "ui",
    "widget",
    "screen",
    "mobile",
    "material",
    "dart",
    "list",
    "listview",
    "detail",
    "navigation",
    "master"
  ],
  "untested": true,
  "vars": {
    "title": {
      "default": "My App"
    },
    "seed_color": {
      "default": "6750A4",
      "desc": "hex RGB for the color scheme"
    },
    "items": {
      "default": [
        "Apples",
        "Bananas",
        "Cherries"
      ],
      "desc": "list of item names"
    }
  }
}
---
import 'dart:convert';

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
        colorScheme: ColorScheme.fromSeed(seedColor: Color(int.parse('FF' {{seed_color|q}}, radix: 16))),
        useMaterial3: true,
      ),
      home: const ListPage(),
    );
  }
}

final List<String> items = List<String>.from(jsonDecode({{items|jsonq}}) as List);

class ListPage extends StatelessWidget {
  const ListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text({{title|q}})),
      body: ListView.separated(
        itemCount: items.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, i) => ListTile(
          leading: CircleAvatar(child: Text(items[i][0])),
          title: Text(items[i]),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailPage(name: items[i]))),
        ),
      ),
    );
  }
}

class DetailPage extends StatelessWidget {
  const DetailPage({super.key, required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: Center(child: Text(name, style: Theme.of(context).textTheme.displaySmall)),
    );
  }
}
