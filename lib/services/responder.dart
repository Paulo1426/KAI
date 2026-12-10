const _dias = [
  'lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo', //
];
const _meses = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', //
  'septiembre', 'octubre', 'noviembre', 'diciembre',
];

// shortcut: palabras clave fijas; se reemplaza por el modelo de IA en el paso 2.
String responder(String texto, DateTime ahora) {
  final t = texto
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u');
  bool dice(String patron) => RegExp('\\b($patron)\\b').hasMatch(t);

  if (dice('que hora|la hora')) {
    final h = ahora.hour % 12 == 0 ? 12 : ahora.hour % 12;
    final m = ahora.minute.toString().padLeft(2, '0');
    return '${h == 1 ? 'Es la' : 'Son las'} $h:$m.';
  }
  if (dice('que dia|que fecha|la fecha')) {
    return 'Hoy es ${_dias[ahora.weekday - 1]} ${ahora.day} de '
        '${_meses[ahora.month - 1]} de ${ahora.year}.';
  }
  if (dice('como te llamas|quien eres')) {
    return 'Me llamo KAI y soy tu asistente.';
  }
  if (dice('hola|buenos dias|buenas tardes|buenas noches')) {
    return 'Hola, soy KAI. ¿En qué te ayudo?';
  }
  return 'Te escuché decir: $texto. Todavía no sé hacer eso.';
}
