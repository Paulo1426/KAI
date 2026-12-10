import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/home_screen.dart';
import 'services/cerebro.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (hayServidor) {
    await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);
  }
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
