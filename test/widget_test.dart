import 'package:kai/main.dart';
import 'package:kai/services/responder.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  final ahora = DateTime(2026, 12, 10, 13, 5);

  test('responde hora, fecha y saludo', () {
    expect(responder('¿Qué hora es?', ahora), 'Es la 1:05.');
    expect(
      responder('qué día es hoy', ahora),
      'Hoy es jueves 10 de diciembre de 2026.',
    );
    expect(responder('Hola', ahora), startsWith('Hola, soy KAI'));
  });

  test('no confunde palabras parecidas', () {
    expect(responder('ahora no', ahora), isNull);
    expect(responder('hola, cuéntame un chiste', ahora), isNull);
    expect(responder('¿a qué hora abre el banco?', ahora), isNull);
  });

  testWidgets('la primera vez pide elegir voz', (tester) async {
    await tester.pumpWidget(const KaiApp(primeraVez: true));
    expect(find.text('Voz masculina'), findsOneWidget);
    expect(find.text('Voz femenina'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Continuar'), 300);
  });

  testWidgets('muestra el botón de hablar', (tester) async {
    await tester.pumpWidget(const KaiApp());
    expect(find.byIcon(Icons.mic), findsOneWidget);
    expect(find.byType(SwitchListTile), findsOneWidget);
  });
}
