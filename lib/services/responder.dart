const _dias = [
  'lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo', //
];
const _meses = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', //
  'septiembre', 'octubre', 'noviembre', 'diciembre',
];

const _numeros = [
  'cero', 'uno', 'dos', 'tres', 'cuatro', 'cinco', 'seis', 'siete', 'ocho', //
  'nueve', 'diez', 'once', 'doce', 'trece', 'catorce', 'quince', 'dieciséis',
  'diecisiete', 'dieciocho', 'diecinueve', 'veinte', 'veintiuno', 'veintidós',
  'veintitrés', 'veinticuatro', 'veinticinco', 'veintiséis', 'veintisiete',
  'veintiocho', 'veintinueve',
];
const _decenas = {3: 'treinta', 4: 'cuarenta', 5: 'cincuenta'};

String _numero(int n) => n < 30
    ? _numeros[n]
    : '${_decenas[n ~/ 10]}${n % 10 == 0 ? '' : ' y ${_numeros[n % 10]}'}';

/// La hora como se dice en voz alta: "Son las cinco y diez de la tarde."
String horaHablada(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final minutos = switch (t.minute) {
    0 => ' en punto',
    15 => ' y cuarto',
    30 => ' y media',
    _ => ' y ${_numero(t.minute)}',
  };
  final momento = switch (t.hour) {
    < 6 => 'de la madrugada',
    < 12 => 'de la mañana',
    12 => 'del mediodía',
    < 19 => 'de la tarde',
    _ => 'de la noche',
  };
  return '${h == 1 ? 'Es la una' : 'Son las ${_numero(h)}'}$minutos $momento.';
}

/// Lo que KAI contesta sin servidor. Devuelve null si le toca a la IA.
String? responder(String texto, DateTime ahora) {
  final t = texto
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u');
  // Solo la frase completa: "a qué hora abre el banco" le toca a la IA.
  bool dice(String patron) =>
      RegExp('^\\W*(?:$patron)(?: kai)?(?: por favor)?\\W*\$').hasMatch(t);

  if (dice('que hora es|que horas son|dime la hora|me dices la hora')) {
    return horaHablada(ahora);
  }
  if (dice('que (?:dia|fecha) es(?: hoy)?|dime la fecha')) {
    return 'Hoy es ${_dias[ahora.weekday - 1]} ${ahora.day} de '
        '${_meses[ahora.month - 1]} de ${ahora.year}.';
  }
  if (dice('como te llamas|quien eres')) {
    return 'Me llamo KAI y soy tu asistente.';
  }
  if (dice('hola|buenos dias|buenas tardes|buenas noches')) {
    return 'Hola, soy KAI. ¿En qué te ayudo?';
  }
  return null;
}
