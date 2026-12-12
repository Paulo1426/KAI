import 'dart:convert';

import 'package:flutter/services.dart';

const _canal = MethodChannel('kai/acciones');

/// Ejecuta en el teléfono lo que pidió la IA y devuelve la frase para decir.
Future<String> ejecutarAccion(String nombre, Map args) async {
  final datos = Map<String, Object?>.from(args);
  try {
    if (nombre == 'recordatorio') {
      final inicio = DateTime.parse(datos['fecha_hora'] as String);
      datos['inicio'] = inicio.millisecondsSinceEpoch;
      datos['fin'] = inicio
          .add(
            Duration(minutes: (datos['duracion_min'] as num?)?.toInt() ?? 60),
          )
          .millisecondsSinceEpoch;
    }
    if (nombre == 'agenda') {
      return await _agenda(DateTime.parse(datos['fecha'] as String));
    }
    return await _canal.invokeMethod<String>(nombre, datos) ?? 'Listo.';
  } on MissingPluginException {
    return 'Eso todavía solo funciona en Android.';
  } on PlatformException {
    return 'No pude hacerlo en este teléfono.';
  }
}

/// Lo que hay en el calendario del teléfono el [dia], dicho en voz alta.
Future<String> _agenda(DateTime dia) async {
  final r =
      jsonDecode(
            await _canal.invokeMethod<String>('agenda', {
                  'anio': dia.year,
                  'mes': dia.month,
                  'dia': dia.day,
                }) ??
                '{"items":[]}',
          )
          as Map;
  return r['error'] as String? ?? frasesAgenda(r['items'] as List, dia);
}

/// La frase de la agenda: "Hoy tienes 2 eventos: Dentista a las 5; ..." Trae lo
/// que el usuario escribió en su calendario; solo se queda en la pantalla.
String frasesAgenda(List items, DateTime dia, {DateTime? ahora}) {
  final hoy = ahora ?? DateTime.now();
  final cuando = DateTime(
    dia.year,
    dia.month,
    dia.day,
  ).difference(DateTime(hoy.year, hoy.month, hoy.day)).inDays;
  final nombre = switch (cuando) {
    0 => 'Hoy',
    1 => 'Mañana',
    _ => 'Ese día',
  };
  if (items.isEmpty) return '$nombre no tienes eventos.';
  final partes = [
    for (final e in items.cast<Map>())
      () {
        final titulo = (e['titulo'] as String?)?.trim();
        final nombreEvento = titulo == null || titulo.isEmpty
            ? 'Sin título'
            : titulo;
        if (e['todo_el_dia'] == true) return '$nombreEvento, todo el día';
        final t = DateTime.fromMillisecondsSinceEpoch(e['inicio'] as int);
        return '$nombreEvento a las ${t.hour % 12 == 0 ? 12 : t.hour % 12}'
            '${t.minute == 0 ? '' : ':${t.minute.toString().padLeft(2, '0')}'}';
      }(),
  ];
  return '$nombre tienes ${items.length} '
      '${items.length == 1 ? 'evento' : 'eventos'}: ${partes.join('; ')}.';
}

/// Llama a [alInvocar] cuando abren KAI como asistente del teléfono, también
/// cuando eso es lo que arranca la app.
Future<void> escucharInvocaciones(void Function() alInvocar) async {
  _canal.setMethodCallHandler((orden) async {
    if (orden.method == 'invocado') alInvocar();
  });
  try {
    if (await _canal.invokeMethod<bool>('fue_invocado') ?? false) alInvocar();
  } on MissingPluginException {
    // Solo Android tiene asistente.
  }
}

/// Si está encendida la espera de "oye KAI".
Future<bool> escuchaActiva() async {
  try {
    return await _canal.invokeMethod<bool>('escucha_activa') ?? false;
  } on MissingPluginException {
    return false;
  }
}

/// Suelta el micrófono mientras la app lo usa o está hablando.
Future<void> pausarEscucha(bool pausa) async {
  try {
    await _canal.invokeMethod<void>('pausar_escucha', {'pausa': pausa});
  } on MissingPluginException {
    // Solo Android escucha en segundo plano.
  }
}

/// Pide de una vez los permisos que usa la app y espera la respuesta.
Future<void> pedirPermisos() async {
  try {
    await _canal.invokeMethod<void>('pedir_permisos');
  } on MissingPluginException {
    // Fuera de Android se piden al usar cada función.
  }
}

/// Reproduce un archivo de audio y termina cuando acaba o lo detienen.
Future<void> reproducirAudio(String ruta) =>
    _canal.invokeMethod<void>('reproducir', {'ruta': ruta});

Future<void> detenerAudio() async {
  try {
    await _canal.invokeMethod<void>('callar');
  } on MissingPluginException {
    // Solo Android reproduce la voz de KAI.
  }
}
