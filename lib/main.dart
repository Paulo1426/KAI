import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/bienvenida_screen.dart';
import 'screens/home_screen.dart';
import 'services/cerebro.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (hayServidor) {
    await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);
  }
  final preferencias = await SharedPreferences.getInstance();
  final configurado = preferencias.getBool(claveConfigurado) ?? false;
  runApp(KaiApp(primeraVez: !configurado));
}

class KaiApp extends StatelessWidget {
  const KaiApp({super.key, this.primeraVez = false});

  final bool primeraVez;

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
      home: primeraVez
          ? BienvenidaScreen(
              alTerminar: (context) => Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
              ),
            )
          : const HomeScreen(),
    );
  }
}
