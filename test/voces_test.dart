import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kai/services/cerebro.dart';
import 'package:kai/services/voces.dart';

void main() {
  test('los nombres de contactos no salen del teléfono', () {
    expect(
      sinContactos('llamar', 'Toca llamar para Ana.'),
      isNot(contains('Ana')),
    );
    expect(
      sinContactos('whatsapp', 'Chat con Ana listo.'),
      isNot(contains('Ana')),
    );
    expect(
      sinContactos(
        'llamar',
        'Encontré varios: Ana, Ana Gómez. ¿A quién llamo?',
      ),
      'Encontré varios contactos. ¿A cuál?',
    );
    expect(
      sinContactos('sms', 'Mensaje para Ana listo.'),
      'Revisa la pantalla.',
    );
    expect(
      sinContactos(
        'agenda',
        'Hoy tienes 2 eventos: Dentista a las 5; Ana a las 6.',
      ),
      'Hoy tienes 2 eventos. Los ves en la pantalla.',
    );
    expect(
      sinContactos('agenda', 'Hoy no tienes eventos.'),
      'Hoy no tienes eventos.',
    );
    expect(sinContactos(null, 'Son las 3.'), 'Son las 3.');
  });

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
