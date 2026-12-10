import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../services/acciones.dart';
import '../services/cerebro.dart';
import '../services/responder.dart';
import '../services/voces.dart';
import 'bienvenida_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _voz = SpeechToText();
  final _habla = FlutterTts();
  final _cerebro = Cerebro();
  Voz? _timbre; // la voz elegida

  int _turno = 0; // para descartar respuestas que llegan tarde

  bool _escuchando = false;
  bool _respondido = false;
  bool _manosLibres = false;
  String _oido = '';
  String _respuesta = 'Toca el micrófono y háblame.';

  @override
  void initState() {
    super.initState();
    escucharInvocaciones(() {
      if (mounted && !_escuchando) _alternar();
    });
    _habla.awaitSpeakCompletion(true); // para reanudar la escucha al terminar
    _alVolver = AppLifecycleListener(onResume: _revisarEscucha);
    _revisarEscucha();
  }

  late final AppLifecycleListener _alVolver;

  // Se puede apagar desde la notificación, así que se pregunta al teléfono.
  Future<void> _revisarEscucha() async {
    final activa = await escuchaActiva();
    if (mounted) setState(() => _manosLibres = activa);
  }

  Future<void> _cambiarEscucha(bool encender) async {
    _mostrar(
      await ejecutarAccion(
        encender ? 'activar_escucha' : 'desactivar_escucha',
        {},
      ),
    );
    await _revisarEscucha();
  }

  Future<void> _cambiarVoz() async {
    await _habla.stop();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BienvenidaScreen(
          soloVoz: true,
          alTerminar: (context) => Navigator.of(context).pop(),
        ),
      ),
    );
    _timbre = null;
  }

  Future<void> _elegirComoAsistente() async {
    _mostrar(await ejecutarAccion('ajustes_asistente', {}));
  }

  @override
  void dispose() {
    _alVolver.dispose();
    _voz.cancel();
    _habla.stop();
    super.dispose();
  }

  Future<void> _alternar() async {
    if (_escuchando) {
      await _voz.stop();
      return;
    }
    try {
      _turno++;
      await _habla.stop(); // para que no se escuche a sí misma
      await pausarEscucha(true);
      final disponible = await _voz.initialize(
        onStatus: _alCambiarEstado,
        onError: (e) => _mostrarError(e.errorMsg),
        options: [SpeechToText.androidNoBluetooth],
      );
      if (!mounted) return;
      if (!disponible) {
        pausarEscucha(false);
        _mostrar(
          'No puedo usar el micrófono. Revisa el permiso y que el teléfono '
          'tenga reconocimiento de voz.',
        );
        return;
      }
      setState(() {
        _escuchando = true;
        _respondido = false;
        _oido = '';
        _respuesta = 'Escuchando…';
      });
      await _voz.listen(
        onResult: (r) {
          if (!mounted) return;
          setState(() => _oido = r.recognizedWords);
          if (r.finalResult) _contestar(r.recognizedWords);
        },
        listenOptions: SpeechListenOptions(
          localeId: 'es_CO',
          pauseFor: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      _mostrarError('$e');
    }
  }

  Future<void> _contestar(String texto) async {
    if (_respondido || texto.trim().isEmpty) return;
    _respondido = true;
    final turno = ++_turno;
    var respuesta = responder(texto, DateTime.now());
    if (respuesta == null && hayServidor) {
      _mostrar('Pensando…');
      respuesta = await _cerebro.preguntar(texto);
      if (!mounted || turno != _turno) return;
    }
    respuesta ??= 'Te escuché decir: $texto. Todavía no sé hacer eso.';
    _mostrar(respuesta);
    try {
      await aplicarVoz(_habla, _timbre ??= await vozElegida(_habla));
      await _habla.speak(respuesta);
    } finally {
      if (turno == _turno) await pausarEscucha(false);
    }
  }

  void _alCambiarEstado(String estado) {
    if (!mounted || estado == SpeechToText.listeningStatus) return;
    if (_oido.isEmpty) pausarEscucha(false); // si oyó algo, reanuda al contestar
    setState(() {
      _escuchando = false;
      if (_oido.isEmpty && _respuesta == 'Escuchando…') {
        _respuesta = 'No te escuché. Toca el micrófono e inténtalo otra vez.';
      }
    });
  }

  void _mostrarError(String error) {
    debugPrint('Error de voz: $error');
    pausarEscucha(false);
    final sinVoz = error == 'error_no_match' || error == 'error_speech_timeout';
    _mostrar(switch (error) {
      _ when sinVoz => 'No te escuché. Toca el micrófono e inténtalo otra vez.',
      // Pasa cuando el teléfono no tiene un servicio de reconocimiento de voz.
      'error_client' =>
        'No pude usar el reconocimiento de voz. Revisa que "Servicios de voz '
            'de Google" esté instalado y activo.',
      _ => 'No pude escucharte ($error).',
    });
  }

  void _mostrar(String respuesta) {
    if (!mounted) return;
    setState(() {
      _escuchando = false;
      _respuesta = respuesta;
    });
  }

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('KAI'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _cambiarVoz,
            tooltip: 'Cambiar la voz de KAI',
            icon: const Icon(Icons.record_voice_over),
          ),
          IconButton(
            onPressed: _elegirComoAsistente,
            tooltip: 'Usar KAI como asistente del teléfono',
            icon: const Icon(Icons.assistant),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 140),
          child: Column(
            spacing: 24,
            children: [
              SwitchListTile(
                title: const Text('Esperar «oye KAI»'),
                subtitle: const Text(
                  'También con la app cerrada. Gasta más batería.',
                ),
                value: _manosLibres,
                onChanged: _cambiarEscucha,
              ),
              if (_oido.isNotEmpty)
                Text(
                  '“$_oido”',
                  style: estilos.titleMedium,
                  textAlign: TextAlign.center,
                ),
              Semantics(
                liveRegion: true,
                child: Text(
                  _respuesta,
                  style: estilos.headlineSmall,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: FloatingActionButton.large(
        onPressed: _alternar,
        tooltip: _escuchando ? 'Dejar de escuchar' : 'Hablar',
        child: Icon(_escuchando ? Icons.stop : Icons.mic),
      ),
    );
  }
}
