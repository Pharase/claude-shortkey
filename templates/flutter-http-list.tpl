{
  "id": "flutter-http-list",
  "lang": "flutter",
  "family": "http-list",
  "desc": "Flutter: fetch a JSON list from a URL and show it with loading, error and pull-to-refresh (needs package http)",
  "tags": [
    "flutter",
    "app",
    "ui",
    "widget",
    "screen",
    "mobile",
    "material",
    "dart",
    "http",
    "fetch",
    "api",
    "json",
    "list",
    "network",
    "futurebuilder"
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
    "url": {
      "default": "https://jsonplaceholder.typicode.com/users"
    },
    "field": {
      "default": "name",
      "desc": "field shown per item"
    }
  }
}
---
// Requires: flutter pub add http
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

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
      home: const RemoteListPage(),
    );
  }
}

class RemoteListPage extends StatefulWidget {
  const RemoteListPage({super.key});

  @override
  State<RemoteListPage> createState() => _RemoteListPageState();
}

class _RemoteListPageState extends State<RemoteListPage> {
  late Future<List<dynamic>> _future = _load();

  Future<List<dynamic>> _load() async {
    final res = await http.get(Uri.parse({{url|q}}));
    if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
    return jsonDecode(res.body) as List<dynamic>;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text({{title|q}})),
      body: FutureBuilder<List<dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
          final items = snap.data!;
          return RefreshIndicator(
            onRefresh: () async {
              final next = _load();
              setState(() => _future = next);
              await next;
            },
            child: ListView.builder(
              itemCount: items.length,
              itemBuilder: (_, i) => ListTile(title: Text('${items[i][{{field|q}}] ?? items[i]}')),
            ),
          );
        },
      ),
    );
  }
}
