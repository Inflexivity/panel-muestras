import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ui/panel.dart';

void main() {
  runApp(const ProviderScope(child: AppPanel()));
}

class AppPanel extends StatelessWidget {
  const AppPanel({super.key});

  static const _azul = Color(0xFF1E5AA8);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Panel de muestras',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: _azul, useMaterial3: true),
      darkTheme: ThemeData(colorSchemeSeed: _azul, brightness: Brightness.dark, useMaterial3: true),
      home: const PanelMuestras(),
    );
  }
}
