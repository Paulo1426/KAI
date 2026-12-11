import 'package:flutter_test/flutter_test.dart';
import 'package:kai/services/google.dart';

void main() {
  final hoy = DateTime(2026, 12, 11, 9);

  test('la agenda vacía lo dice', () {
    expect(frasesAgenda([], hoy, ahora: hoy), 'Hoy no tienes eventos.');
    expect(
      frasesAgenda([], hoy.add(const Duration(days: 1)), ahora: hoy),
      'Mañana no tienes eventos.',
    );
  });

  test('la agenda dice cuántos hay, la hora y los de todo el día', () {
    final frase = frasesAgenda(
      [
        {
          'summary': 'Dentista',
          'start': {
            'dateTime': DateTime(2026, 12, 11, 17, 30).toIso8601String(),
          },
        },
        {
          'summary': 'Cumpleaños',
          'start': {'date': '2026-12-11'},
        },
        {
          'start': {
            'dateTime': DateTime(2026, 12, 11, 8).toUtc().toIso8601String(),
          },
        },
      ],
      hoy,
      ahora: hoy,
    );
    expect(
      frase,
      'Hoy tienes 3 eventos: Dentista a las 5:30; Cumpleaños, todo el día; '
      'Sin título a las 8.',
    );
  });

  test('con un solo evento va en singular', () {
    expect(
      frasesAgenda(
        [
          {
            'summary': 'Gym',
            'start': {'date': '2026-12-11'},
          },
        ],
        hoy,
        ahora: hoy,
      ),
      'Hoy tienes 1 evento: Gym, todo el día.',
    );
  });
}
