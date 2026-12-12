import 'package:flutter_test/flutter_test.dart';
import 'package:kai/services/acciones.dart';

void main() {
  final hoy = DateTime(2026, 12, 11, 9);
  int ms(int h, [int m = 0]) =>
      DateTime(2026, 12, 11, h, m).millisecondsSinceEpoch;

  test('la agenda vacía lo dice', () {
    expect(frasesAgenda([], hoy, ahora: hoy), 'Hoy no tienes eventos.');
    expect(
      frasesAgenda([], hoy.add(const Duration(days: 1)), ahora: hoy),
      'Mañana no tienes eventos.',
    );
  });

  test('la agenda dice cuántos hay, la hora y los de todo el día', () {
    expect(
      frasesAgenda(
        [
          {'titulo': 'Dentista', 'inicio': ms(17, 30), 'todo_el_dia': false},
          {'titulo': 'Cumpleaños', 'inicio': ms(0), 'todo_el_dia': true},
          {'titulo': null, 'inicio': ms(8), 'todo_el_dia': false},
        ],
        hoy,
        ahora: hoy,
      ),
      'Hoy tienes 3 eventos: Dentista a las 5:30; Cumpleaños, todo el día; '
      'Sin título a las 8.',
    );
  });

  test('con un solo evento va en singular', () {
    expect(
      frasesAgenda(
        [
          {'titulo': 'Gym', 'inicio': ms(0), 'todo_el_dia': true},
        ],
        hoy,
        ahora: hoy,
      ),
      'Hoy tienes 1 evento: Gym, todo el día.',
    );
  });
}
