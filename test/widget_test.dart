import 'package:kai/main.dart';
import 'package:kai/services/responder.dart';
import 'package:kai/widgets/boton_microfono.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  final ahora = DateTime(2026, 12, 10, 13, 5);

  test('responde hora, fecha y saludo', () {
    expect(responder('¿Qué hora es?', ahora), 'Es la una y cinco de la tarde.');
    expect(responder('dime la hora por favor', ahora), isNotNull);
    expect(
      responder('qué día es hoy', ahora),
      'Hoy es jueves 10 de diciembre de 2026.',
    );
    expect(responder('Hola', ahora), startsWith('Hola, soy KAI'));
  });

  test('dice la hora como se habla', () {
    String a(int h, int m) => horaHablada(DateTime(2026, 12, 10, h, m));
    expect(a(0, 0), 'Son las doce en punto de la madrugada.');
    expect(a(9, 21), 'Son las nueve y veintiuno de la mañana.');
    expect(a(12, 30), 'Son las doce y media del mediodía.');
    expect(a(17, 19), 'Son las cinco y diecinueve de la tarde.');
    expect(a(18, 15), 'Son las seis y cuarto de la tarde.');
    expect(a(19, 58), 'Son las siete y cincuenta y ocho de la noche.');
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
    expect(find.text('Continuar'), findsOneWidget);
  });

  testWidgets('el botón del micrófono avisa al tocarlo', (tester) async {
    var toques = 0;
    Widget boton(bool escuchando) => MaterialApp(
      home: Center(
        child: BotonMicrofono(
          lado: 96,
          escuchando: escuchando,
          alPulsar: () => toques++,
        ),
      ),
    );
    await tester.pumpWidget(boton(false));
    await tester.tap(find.byTooltip('Hablar'));
    expect(toques, 1);
    await tester.pumpWidget(boton(true));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byTooltip('Dejar de escuchar'), findsOneWidget);
    await tester.tap(find.byTooltip('Dejar de escuchar'));
    expect(toques, 2);
  });

  testWidgets('muestra el botón de hablar', (tester) async {
    await tester.pumpWidget(const KaiApp());
    expect(find.byTooltip('Hablar'), findsOneWidget);
    expect(find.byType(SwitchListTile), findsOneWidget);
  });
}
