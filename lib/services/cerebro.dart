import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'acciones.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseKey = String.fromEnvironment('SUPABASE_KEY');
const hayServidor = supabaseUrl != '' && supabaseKey != '';

/// El cliente del servidor, con una sesión anónima si no había ninguna.
Future<SupabaseClient> _conSesion() async {
  final supabase = Supabase.instance.client;
  if (supabase.auth.currentSession == null) {
    await supabase.auth.signInAnonymously();
  }
  return supabase;
}

/// El audio WAV de [texto] dicho con la voz 'hombre' o 'mujer'.
Future<Uint8List> pedirVoz(String texto, String voz) async {
  if (!hayServidor) throw StateError('No hay servidor configurado.');
  final res = await (await _conSesion()).functions
      .invoke(
        'hablar',
        body: {
          'texto': texto.length > 600 ? texto.substring(0, 600) : texto,
          'voz': voz,
        },
      )
      .timeout(const Duration(seconds: 20));
  return res.data as Uint8List;
}

/// Lo que se puede mandar fuera del teléfono: al llamar o escribir, la frase
/// trae nombres de contactos. Si era una duda entre varios, se conserva la
/// pregunta para que la IA entienda la respuesta.
String sinContactos(String? accion, String frase) {
  // La agenda trae lo que el usuario escribió en su calendario: solo el total.
  if (accion == 'agenda') {
    return frase.contains(':')
        ? '${frase.split(':').first}. Los ves en la pantalla.'
        : frase;
  }
  if (!const {'llamar', 'whatsapp', 'sms'}.contains(accion)) return frase;
  return frase.trimRight().endsWith('?')
      ? 'Encontré varios contactos. ¿A cuál?'
      : 'Revisa la pantalla.';
}

/// Pregunta a la IA a través del servidor y recuerda los últimos turnos.
class Cerebro {
  var _historial = <Map<String, String>>[];

  static ({String texto, String enVoz}) _ambos(String frase) =>
      (texto: frase, enVoz: frase);

  /// [texto] es lo que se muestra; [enVoz] lo que se puede mandar a decir al
  /// servidor.
  Future<({String texto, String enVoz})> preguntar(String texto) async {
    final mensajes = [
      ..._historial,
      {
        'rol': 'user',
        'texto': texto.length > 1000 ? texto.substring(0, 1000) : texto,
      },
    ];
    try {
      final res = await (await _conSesion()).functions
          .invoke(
            'preguntar',
            body: {
              'mensajes': mensajes,
              'ahora': DateTime.now().toIso8601String(),
            },
          )
          .timeout(const Duration(seconds: 20));
      final datos = res.data as Map;
      final accion = datos['accion'] as Map?;
      final respuesta = accion == null
          ? datos['respuesta'] as String
          : await ejecutarAccion(
              accion['nombre'] as String,
              accion['args'] as Map,
            );
      final recordado = sinContactos(accion?['nombre'] as String?, respuesta);
      mensajes.add({'rol': 'model', 'texto': recordado});
      _historial = mensajes.length > 6
          ? mensajes.sublist(mensajes.length - 6)
          : mensajes;
      return (texto: respuesta, enVoz: recordado);
    } on FunctionException catch (e) {
      debugPrint('Error del servidor: $e');
      return _ambos(
        e.status == 429
            ? 'Llegaste al límite de preguntas por hoy.'
            : 'Mi servidor tuvo un problema. Inténtalo en un momento.',
      );
    } catch (e) {
      debugPrint('Error al preguntar: $e');
      return _ambos(
        'No pude conectarme. Revisa tu internet e inténtalo otra vez.',
      );
    }
  }
}
