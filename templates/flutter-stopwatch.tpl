{
  "id": "flutter-stopwatch",
  "lang": "flutter",
  "family": "stopwatch",
  "desc": "Flutter: stopwatch / timer screen with start, pause, reset and laps",
  "tags": [
    "flutter",
    "app",
    "ui",
    "widget",
    "screen",
    "mobile",
    "material",
    "dart",
    "timer",
    "stopwatch",
    "clock",
    "countdown",
    "laps"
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
import 'dart:async';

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
      home: const StopwatchPage(),
    );
  }
}

class StopwatchPage extends StatefulWidget {
  const StopwatchPage({super.key});

  @override
  State<StopwatchPage> createState() => _StopwatchPageState();
}

class _StopwatchPageState extends State<StopwatchPage> {
  final _watch = Stopwatch();
  final _laps = <Duration>[];
  Timer? _ticker;

  String _fmt(Duration d) =>
      '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}.${(d.inMilliseconds % 1000 ~/ 10).toString().padLeft(2, '0')}';

  void _toggle() {
    setState(() {
      if (_watch.isRunning) {
        _watch.stop();
        _ticker?.cancel();
      } else {
        _watch.start();
        _ticker = Timer.periodic(const Duration(milliseconds: 30), (_) => setState(() {}));
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text({{title|q}})),
      body: Column(
        children: [
          const SizedBox(height: 48),
          Text(_fmt(_watch.elapsed), style: Theme.of(context).textTheme.displayMedium),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FilledButton(onPressed: _toggle, child: Text(_watch.isRunning ? 'Pause' : 'Start')),
              const SizedBox(width: 12),
              OutlinedButton(
                onPressed: _watch.isRunning ? () => setState(() => _laps.insert(0, _watch.elapsed)) : null,
                child: const Text('Lap'),
              ),
              const SizedBox(width: 12),
              TextButton(onPressed: () => setState(() { _watch.reset(); _laps.clear(); }), child: const Text('Reset')),
            ],
          ),
          Expanded(
            child: ListView(
              children: [for (var i = 0; i < _laps.length; i++) ListTile(leading: Text('Lap ${_laps.length - i}'), title: Text(_fmt(_laps[i])))],
            ),
          ),
        ],
      ),
    );
  }
}
