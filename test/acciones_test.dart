import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kai/services/acciones.dart';

void main() {
  final mensajero =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const canal = MethodChannel('kai/acciones');

  test('manda el recordatorio con la hora en milisegundos', () async {
    MethodCall? orden;
    mensajero.setMockMethodCallHandler(canal, (c) async {
      orden = c;
      return 'hecho';
    });
    final r = await ejecutarAccion('recordatorio', {
      'titulo': 'x',
      'fecha_hora': '2026-12-11T08:00:00',
    });
    expect(r, 'hecho');
    expect(
      (orden!.arguments as Map)['inicio'],
      DateTime(2026, 12, 11, 8).millisecondsSinceEpoch,
    );
  });

  test('avisa si la app arrancó como asistente', () async {
    var veces = 0;
    mensajero.setMockMethodCallHandler(canal, (c) async => true);
    await escucharInvocaciones(() => veces++);
    expect(veces, 1);
  });

  test('sin código nativo lo dice', () async {
    mensajero.setMockMethodCallHandler(canal, null);
    expect(await ejecutarAccion('mapa', {}), contains('Android'));
  });
}
