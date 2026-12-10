import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'acciones.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseKey = String.fromEnvironment('SUPABASE_KEY');
const hayServidor = supabaseUrl != '' && supabaseKey != '';

/// Pregunta a la IA a través del servidor y recuerda los últimos turnos.
class Cerebro {
  var _historial = <Map<String, String>>[];

  Future<String> preguntar(String texto) async {
    final mensajes = [
      ..._historial,
      {
        'rol': 'user',
        'texto': texto.length > 1000 ? texto.substring(0, 1000) : texto,
      },
    ];
    try {
      final supabase = Supabase.instance.client;
      if (supabase.auth.currentSession == null) {
        await supabase.auth.signInAnonymously();
      }
      final res = await supabase.functions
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
          : await ejecutarAccion(accion['nombre'] as String, accion['args'] as Map);
      // Lo que dice al llamar trae nombres de contactos: no salen del teléfono.
      final recordado = accion?['nombre'] == 'llamar'
          ? 'Preparé la llamada.'
          : respuesta;
      mensajes.add({'rol': 'model', 'texto': recordado});
      _historial = mensajes.length > 6
          ? mensajes.sublist(mensajes.length - 6)
          : mensajes;
      return respuesta;
    } on FunctionException catch (e) {
      debugPrint('Error del servidor: $e');
      if (e.status == 429) return 'Llegaste al límite de preguntas por hoy.';
      return 'Mi servidor tuvo un problema. Inténtalo en un momento.';
    } catch (e) {
      debugPrint('Error al preguntar: $e');
      return 'No pude conectarme. Revisa tu internet e inténtalo otra vez.';
    }
  }
}
