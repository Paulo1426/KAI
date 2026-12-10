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
