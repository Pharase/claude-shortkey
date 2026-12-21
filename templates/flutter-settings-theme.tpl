{
  "id": "flutter-settings-theme",
  "lang": "flutter",
  "family": "settings-theme",
  "desc": "Flutter: settings page with switches, a slider and a working dark mode toggle",
  "tags": [
    "flutter",
    "app",
    "ui",
    "widget",
    "screen",
    "mobile",
    "material",
    "dart",
    "settings",
    "preferences",
    "dark",
    "theme",
    "mode",
    "switch",
    "toggle"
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

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  ThemeMode _mode = ThemeMode.light;

  @override
  Widget build(BuildContext context) {
    final seed = Color(int.parse('FF' + {{seed_color|q}}, radix: 16));
    return MaterialApp(
      title: {{title|q}},
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: seed), useMaterial3: true),
      darkTheme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.dark), useMaterial3: true),
      themeMode: _mode,
      home: SettingsPage(
        dark: _mode == ThemeMode.dark,
        onDarkChanged: (v) => setState(() => _mode = v ? ThemeMode.dark : ThemeMode.light),
      ),
    );
  }
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.dark, required this.onDarkChanged});
  final bool dark;
  final ValueChanged<bool> onDarkChanged;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _notifications = true;
  double _fontScale = 1.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          SwitchListTile(title: const Text('Dark mode'), value: widget.dark, onChanged: widget.onDarkChanged),
          SwitchListTile(
            title: const Text('Notifications'),
            value: _notifications,
            onChanged: (v) => setState(() => _notifications = v),
          ),
          ListTile(
            title: const Text('Text size'),
            subtitle: Slider(
              value: _fontScale,
              min: 0.8,
              max: 1.6,
              divisions: 8,
              label: _fontScale.toStringAsFixed(1),
              onChanged: (v) => setState(() => _fontScale = v),
            ),
          ),
        ],
      ),
    );
  }
}
