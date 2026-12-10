import 'package:flutter/services.dart';

const _canal = MethodChannel('kai/acciones');

/// Ejecuta en el teléfono lo que pidió la IA y devuelve la frase para decir.
Future<String> ejecutarAccion(String nombre, Map args) async {
  final datos = Map<String, Object?>.from(args);
  if (nombre == 'recordatorio') {
    datos['inicio'] = DateTime.parse(
      datos['fecha_hora'] as String,
    ).millisecondsSinceEpoch;
  }
  try {
    return await _canal.invokeMethod<String>(nombre, datos) ?? 'Listo.';
  } on MissingPluginException {
    return 'Eso todavía solo funciona en Android.';
  } on PlatformException {
    return 'No pude hacerlo en este teléfono.';
  }
}
