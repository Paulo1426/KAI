import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

const claveVoz = 'voz';

class Voz {
  const Voz({this.datos, this.tono = 1.0});

  /// Voz del teléfono; null deja la voz en español por defecto.
  final Map<String, String>? datos;
  final double tono;
}

// Voces de Google que suenan distintas entre sí.
const _preferidas = ['es-us-x-sfb-local', 'es-us-x-esd-local'];

/// Dos voces en español sin internet. Si el teléfono solo tiene una,
/// se diferencian por el tono.
List<Voz> elegirVoces(List<dynamic> disponibles) {
  final utiles = [
    for (final v in disponibles.cast<Map>())
      if ('${v['locale']}'.toLowerCase().startsWith('es') &&
          v['network_required'] != '1' &&
          !'${v['features']}'.contains('notInstalled'))
        {'name': '${v['name']}', 'locale': '${v['locale']}'},
  ];
  int orden(Map<String, String> v) {
    final i = _preferidas.indexOf(v['name']!);
    if (i >= 0) return i;
    final local = v['locale']!;
    return local == 'es-US' || local == 'es-CO' ? 2 : 3;
  }

  utiles.sort((a, b) {
    final porOrden = orden(a).compareTo(orden(b));
    return porOrden != 0 ? porOrden : a['name']!.compareTo(b['name']!);
  });
  // "es-us-x-sfb-local" y "es-us-x-sfb-network" son la misma persona.
  String persona(Map<String, String> v) =>
      v['name']!.replaceAll(RegExp(r'-(local|network)$'), '');
  if (utiles.isNotEmpty) {
    final primera = utiles.first;
    for (final otra in utiles.skip(1)) {
      if (persona(otra) != persona(primera)) {
        return [Voz(datos: primera), Voz(datos: otra)];
      }
    }
  }
  final unica = utiles.isEmpty ? null : utiles.first;
  return [Voz(datos: unica, tono: 1.15), Voz(datos: unica, tono: 0.8)];
}

Future<List<Voz>> vocesDelTelefono(FlutterTts habla) async {
  try {
    return elegirVoces(await habla.getVoices as List<dynamic>);
  } catch (_) {
    return elegirVoces(const []);
  }
}

Future<void> aplicarVoz(FlutterTts habla, Voz voz) async {
  await habla.setLanguage('es-US');
  if (voz.datos != null) await habla.setVoice(voz.datos!);
  await habla.setPitch(voz.tono);
}

Future<Voz> vozElegida(FlutterTts habla) async {
  final guardada = (await SharedPreferences.getInstance()).getInt(claveVoz);
  final voces = await vocesDelTelefono(habla);
  return voces[guardada == 1 ? 1 : 0];
}
