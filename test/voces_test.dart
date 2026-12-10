import 'package:flutter_test/flutter_test.dart';
import 'package:kai/services/voces.dart';

Map<String, String> voz(String nombre, {String red = '0', String extra = ''}) =>
    {
      'name': nombre,
      'locale': nombre.startsWith('en') ? 'en-US' : 'es-US',
      'network_required': red,
      'features': extra,
    };

void main() {
  test('elige dos voces distintas en español y sin internet', () {
    final voces = elegirVoces([
      voz('en-us-x-aaa-local'),
      voz('es-us-x-esd-local'),
      voz('es-us-x-sfb-network', red: '1'),
      voz('es-us-x-sfb-local'),
      voz('es-us-x-zzz-local', extra: 'notInstalled'),
    ]);
    expect(voces.map((v) => v.datos!['name']), [
      'es-us-x-sfb-local',
      'es-us-x-esd-local',
    ]);
  });

  test('con una sola voz cambia el tono', () {
    final voces = elegirVoces([voz('es-us-x-sfb-local')]);
    expect(voces[0].tono, isNot(voces[1].tono));
    expect(elegirVoces(const []).length, 2);
  });
}
