import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kai/main.dart';
import 'package:kai/tema.dart';
import 'package:kai/widgets/aviso_cuenta.dart';
import 'package:kai/widgets/cabe.dart';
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

  testWidgets('una respuesta larga se encoge hasta caber', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 200,
            height: 100,
            child: Cabe(child: Text('palabra ' * 200)),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.byType(Text)).bottom, lessThanOrEqualTo(100.01));
  });

  for (final MapEntry(key: nombre, value: medida) in _pantallas.entries) {
    for (final letra in [1.0, 2.0]) {
      testWidgets('el aviso de cuenta se ve en $nombre con letra x$letra', (
        tester,
      ) async {
        tester.view.physicalSize = medida;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = letra;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        late BuildContext pantalla;
        await tester.pumpWidget(
          MaterialApp(
            theme: temaKai(),
            home: Builder(
              builder: (context) {
                pantalla = context;
                return const SizedBox();
              },
            ),
          ),
        );
        avisarCuenta(
          pantalla,
          icono: Icons.check,
          destacado: true,
          titulo: 'Cuenta vinculada',
          texto:
              'Ya puedes conversar con KAI.\nun.correo.bastante.largo@example.com',
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Cuenta vinculada'), findsOneWidget);

        await tester.tap(find.text('Entendido'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
      });
    }
  }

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
        expect(find.byTooltip('Hablar').hitTestable(), findsOneWidget);
        expect(find.byType(Scrollable), findsNothing);

        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(const KaiApp(primeraVez: true));
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.byType(Scrollable), findsNothing);
        expect(find.text('Continuar').hitTestable(), findsOneWidget);
        expect(
          tester.getRect(find.byType(FilledButton)).bottom,
          lessThanOrEqualTo(medida.height),
        );
      });
    }
  }
}
