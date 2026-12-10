import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kai/services/voces.dart';

void main() {
  testWidgets('sin servidor habla la voz del teléfono', (tester) async {
    final dicho = <MethodCall>[];
    for (final canal in ['flutter_tts', 'kai/acciones']) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        MethodChannel(canal),
        (llamada) async {
          if (llamada.method == 'speak') dicho.add(llamada);
          return canal == 'flutter_tts' ? 1 : null;
        },
      );
    }
    var sono = false;
    final deKai = await Habla().decir(
      'hola',
      Voz.mujer,
      alSonar: () => sono = true,
    );
    expect(deKai, isFalse);
    expect(sono, isTrue);
    expect(dicho, hasLength(1));
  });
}
