{
  "id": "flutter-form-validation",
  "lang": "flutter",
  "family": "form-validation",
  "desc": "Flutter: form with name, email and password fields, validation and submit",
  "tags": [
    "flutter",
    "app",
    "ui",
    "widget",
    "screen",
    "mobile",
    "material",
    "dart",
    "form",
    "validation",
    "input",
    "textfield",
    "signup",
    "register"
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
    "min_password": {
      "default": 8,
      "type": "int"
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
      home: const FormPage(),
    );
  }
}

class FormPage extends StatefulWidget {
  const FormPage({super.key});

  @override
  State<FormPage> createState() => _FormPageState();
}

class _FormPageState extends State<FormPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Welcome, ${_name.text}!')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text({{title|q}})),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your name' : null,
            ),
            TextFormField(
              controller: _email,
              decoration: const InputDecoration(labelText: 'Email'),
              keyboardType: TextInputType.emailAddress,
              validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v ?? '') ? null : 'Enter a valid email',
            ),
            TextFormField(
              controller: _password,
              decoration: const InputDecoration(labelText: 'Password'),
              obscureText: true,
              validator: (v) => (v ?? '').length >= {{min_password}} ? null : 'At least {{min_password}} characters',
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _submit, child: const Text('Submit')),
          ],
        ),
      ),
    );
  }
}
