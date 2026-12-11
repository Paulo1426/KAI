import 'package:flutter/material.dart';

// Diseño "Craftwork": lienzo blanco, placas gris muy claro y un solo acento
// naranja, el del micrófono. Letra: DM Sans (sustituta libre de Euclid Circular).
const lienzo = Color(0xFFFFFFFF);
const vitrina = Color(0xFFF9F9F9); // fondo de las vistas previas
const placa = Color(0xFFF4F4F4);
const accionSuave = Color(0xFFEFEFEF);
const borde = Color(0x1A000000); // negro al 10 %
const bordeFino = Color(0x0F000000); // negro al 6 %
// Más oscuro que el #999 de la guía: con #999 el texto pequeño no llega a 4.5:1.
const textoSecundario = Color(0xFF606060);
const accion = Color(0xFF1E1E1E);
const naranja = Color(0xFFFF5F1F);
const tintaCalida = Color(0xFF140700); // texto sobre el naranja

/// Letra de la guía: [tam] y [altura] en píxeles, [rastro] en em.
TextStyle letra(double tam, double altura, double peso, double rastro) =>
    TextStyle(
      fontFamily: 'DMSans',
      fontSize: tam,
      height: altura / tam,
      letterSpacing: rastro * tam,
      // La fuente es variable: peso y tamaño óptico se piden como ejes.
      fontVariations: [
        FontVariation('wght', peso),
        FontVariation('opsz', tam.clamp(9, 40)),
      ],
    );

ThemeData temaKai() {
  final base = ThemeData(
    fontFamily: 'DMSans',
    colorScheme: ColorScheme.fromSeed(seedColor: accion).copyWith(
      primary: accion,
      onPrimary: Colors.white,
      secondary: naranja,
      onSecondary: tintaCalida,
      surface: lienzo,
      onSurface: Colors.black,
      onSurfaceVariant: textoSecundario,
      outline: borde,
      outlineVariant: bordeFino,
      error: const Color(0xFFDC2626),
    ),
  );
  final textos = base.textTheme
      .merge(
        TextTheme(
          headlineSmall: letra(24, 28, 600, -0.035),
          titleLarge: letra(26, 32, 600, -0.03),
          titleMedium: letra(18, 22, 500, -0.02),
          bodyLarge: letra(16, 22, 500, -0.02),
          bodyMedium: letra(14, 20, 400, -0.01),
          labelLarge: letra(16, 22, 500, -0.02),
        ),
      )
      .apply(bodyColor: Colors.black, displayColor: Colors.black);
  const redondeado10 = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(10)),
  );
  return base.copyWith(
    scaffoldBackgroundColor: lienzo,
    textTheme: textos,
    appBarTheme: AppBarTheme(
      backgroundColor: lienzo,
      foregroundColor: Colors.black,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: letra(20, 26, 600, -0.03).copyWith(color: Colors.black),
    ),
    cardTheme: const CardThemeData(
      color: placa,
      elevation: 0,
      margin: EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(24)),
        side: BorderSide(color: bordeFino),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 46),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: redondeado10,
        backgroundColor: accion,
        foregroundColor: Colors.white,
        textStyle: textos.labelLarge,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (s) =>
            s.contains(WidgetState.selected) ? accion : const Color(0xFFA3A3A3),
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: accion),
  );
}
