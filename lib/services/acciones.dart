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
