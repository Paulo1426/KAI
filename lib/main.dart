import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

void main() {
  runApp(const KaiApp());
}

class KaiApp extends StatelessWidget {
  const KaiApp({super.key});

  @override
  Widget build(BuildContext context) {
    const color = Color(0xFF6C4CF1);
    return MaterialApp(
      title: 'KAI',
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: color)),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: color,
          brightness: Brightness.dark,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
