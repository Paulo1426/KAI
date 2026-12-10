import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/bienvenida_screen.dart';
import 'screens/home_screen.dart';
import 'services/cerebro.dart';
import 'tema.dart';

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
    return MaterialApp(
      title: 'KAI',
      debugShowCheckedModeBanner: false,
      theme: temaKai(),
      // En tablets la letra crece, respetando el ajuste del usuario.
      builder: (context, child) {
        final medidas = MediaQuery.of(context);
        if (medidas.size.shortestSide < 600) return child!;
        return MediaQuery(
          data: medidas.copyWith(
            textScaler: TextScaler.linear(medidas.textScaler.scale(1) * 1.25),
          ),
          child: child!,
        );
      },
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
