{
  "id": "flutter-grid-gallery",
  "lang": "flutter",
  "family": "grid-gallery",
  "desc": "Flutter: responsive photo grid from image URLs with tap-to-zoom",
  "tags": [
    "flutter",
    "app",
    "ui",
    "widget",
    "screen",
    "mobile",
    "material",
    "dart",
    "grid",
    "gallery",
    "images",
    "photos",
    "gridview",
    "responsive"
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
    "image_count": {
      "default": 24,
      "type": "int"
    },
    "image_url": {
      "default": "https://picsum.photos/seed/%d/400/400",
      "desc": "%d is replaced by the index"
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
      home: const GalleryPage(),
    );
  }
}

String imageUrl(int i) => ({{image_url|q}} as String).replaceAll('%d', '$i');

class GalleryPage extends StatelessWidget {
  const GalleryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text({{title|q}})),
      body: GridView.builder(
        padding: const EdgeInsets.all(8),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 180, mainAxisSpacing: 8, crossAxisSpacing: 8),
        itemCount: {{image_count}},
        itemBuilder: (context, i) => GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(), body: InteractiveViewer(child: Center(child: Image.network(imageUrl(i)))))),
          ),
          child: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(imageUrl(i), fit: BoxFit.cover)),
        ),
      ),
    );
  }
}
