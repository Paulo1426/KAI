import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kai/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _pantallas = {
  'teléfono pequeño': Size(320, 480),
  'teléfono': Size(411, 890),
  'teléfono acostado': Size(890, 411),
  'tablet': Size(800, 1280),
  'tablet acostada': Size(1280, 800),
};

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final MapEntry(key: nombre, value: medida) in _pantallas.entries) {
    for (final letra in [1.0, 2.0]) {
      testWidgets('cabe en $nombre con letra x$letra', (tester) async {
        tester.view.physicalSize = medida;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = letra;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await tester.pumpWidget(const KaiApp());
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.byIcon(Icons.mic).hitTestable(), findsOneWidget);

        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(const KaiApp(primeraVez: true));
        await tester.scrollUntilVisible(find.text('Continuar'), 200);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
