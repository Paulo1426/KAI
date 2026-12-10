import 'package:flutter/material.dart';

// Paleta de https://paletacolorpro.com/en/ui-ux-palette-guide: neutros de base,
// azul principal y ámbar solo para lo importante (60-30-10).
const azul = Color(0xFF3B82F6);
const ambar = Color(0xFFF59E0B);
const claro = Color(0xFFF9FAFB);
const tinta = Color(0xFF111827);
const noche = Color(0xFF111827); // fondo oscuro de la pantalla principal

ThemeData temaKai() {
  final base = ThemeData(
    fontFamily: 'Nunito',
    colorScheme: ColorScheme.fromSeed(seedColor: azul).copyWith(
      primary: const Color(0xFF2563EB), // contraste 5:1 con texto blanco
      secondary: azul,
      tertiary: ambar,
      surface: claro,
      onSurface: tinta,
      onSurfaceVariant: const Color(0xFF6B7280),
      error: const Color(0xFFDC2626),
    ),
  );
  // Las dos fuentes son variables: el grosor se pide con fontVariations.
  TextStyle letra(TextStyle estilo, String familia, double grosor) =>
      estilo.copyWith(
        fontFamily: familia,
        fontVariations: [FontVariation('wght', grosor)],
      );
  final t = base.textTheme;
  return base.copyWith(
    scaffoldBackgroundColor: claro,
    textTheme: t.copyWith(
      headlineSmall: letra(t.headlineSmall!, 'Fredoka', 600),
      titleLarge: letra(t.titleLarge!, 'Fredoka', 600),
      titleMedium: letra(t.titleMedium!, 'Fredoka', 500),
      bodyLarge: letra(t.bodyLarge!, 'Nunito', 700),
      bodyMedium: letra(t.bodyMedium!, 'Nunito', 600),
      labelLarge: letra(t.labelLarge!, 'Nunito', 800),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 8,
      shadowColor: azul,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: Color(0xFFBFDBFE), width: 3),
      ),
    ),
  );
}
