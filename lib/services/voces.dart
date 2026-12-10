import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'acciones.dart';
import 'cerebro.dart';

const claveVoz = 'voz';

/// Las dos voces; el nombre es el que entiende el servidor.
enum Voz { hombre, mujer }

Future<Voz> vozElegida() async {
  final guardada = (await SharedPreferences.getInstance()).getInt(claveVoz);
  return Voz.values[guardada == 1 ? 1 : 0];
}

/// Dice frases con la voz de KAI, que genera el servidor.
class Habla {
  final _telefono = FlutterTts();
  int _turno = 0;

  /// Termina cuando acaba de sonar. Devuelve false si tuvo que usar la voz del
  /// teléfono porque la de KAI no llegó. [alSonar] avisa cuando empieza.
  Future<bool> decir(String texto, Voz voz, {VoidCallback? alSonar}) async {
    await callar();
    final turno = _turno;
    try {
      final audio = await pedirVoz(texto, voz.name);
      // Antes de escribir: una frase vieja no debe pisar el audio de la nueva.
      if (turno != _turno) return true;
      final archivo = File('${(await getTemporaryDirectory()).path}/kai.wav');
      await archivo.writeAsBytes(audio);
      if (turno != _turno) return true;
      alSonar?.call();
      await reproducirAudio(archivo.path);
      return true;
    } catch (e) {
      debugPrint('Voz de KAI: $e');
    }
    if (turno != _turno) return false;
    // Sin internet (o sin cupo) habla el teléfono.
    await _telefono.awaitSpeakCompletion(true);
    await _telefono.setLanguage('es-US');
    await _telefono.setPitch(voz == Voz.hombre ? 0.8 : 1.15);
    alSonar?.call();
    await _telefono.speak(texto);
    return false;
  }

  Future<void> callar() async {
    _turno++;
    await detenerAudio();
    await _telefono.stop();
  }
}
