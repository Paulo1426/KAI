import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../services/acciones.dart';
import '../services/google.dart';
import '../services/cerebro.dart';
import '../services/responder.dart';
import '../services/voces.dart';
import '../tema.dart';
import '../widgets/aviso_cuenta.dart';
import '../widgets/boton_microfono.dart';
import '../widgets/cabe.dart';
import 'bienvenida_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _voz = SpeechToText();
  final _habla = Habla();
  final _cerebro = Cerebro();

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
    await _habla.callar();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BienvenidaScreen(
          soloVoz: true,
          alTerminar: (context) => Navigator.of(context).pop(),
        ),
      ),
    );
  }

  Future<void> _cuenta() async {
    final correo = await cuentaGoogle();
    if (!mounted) return;
    final accion = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Cuenta de Google'),
        content: Text(
          correo == null
              ? 'Conéctala para conversar con KAI. Solo uso tu correo para saber quién eres.'
              : 'Conectada como $correo. Sin cuenta, KAI no puede conversar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cerrar'),
          ),
          if (correo != null)
            TextButton(
              onPressed: () => Navigator.pop(c, 'borrar'),
              child: const Text('Borrar mi cuenta'),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(c, 'cambiar'),
            child: Text(correo == null ? 'Conectar con Google' : 'Desconectar'),
          ),
        ],
      ),
    );
    if (accion == null || !mounted) return;
    if (accion == 'borrar' && !await _confirmarBorrado()) return;
    String? aviso;
    try {
      if (accion == 'borrar') {
        await borrarCuenta();
        if (!mounted) return;
        avisarCuenta(
          context,
          icono: Icons.delete_outline,
          titulo: 'Cuenta borrada',
          texto: 'La cuenta de $correo y sus datos se borraron de KAI.',
        );
      } else if (correo != null) {
        await desconectarGoogle();
        if (!mounted) return;
        avisarCuenta(
          context,
          icono: Icons.logout,
          titulo: 'Cuenta desconectada',
          texto: 'Para volver a conversar con KAI, conecta tu cuenta.',
        );
      } else {
        final nuevo = await conectarGoogle();
        if (nuevo == null) {
          aviso = 'No se conectó la cuenta.';
        } else {
          _avisarVinculada(nuevo);
        }
      }
    } on StateError {
      aviso = 'Google todavía no está configurado en esta versión.';
    } catch (e) {
      debugPrint('Cuenta de Google: $e');
      aviso = 'No pude conectar con Google.';
    }
    if (aviso != null && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(aviso)));
    }
  }

  void _avisarVinculada(String correo) {
    if (!mounted) return;
    avisarCuenta(
      context,
      icono: Icons.check,
      destacado: true,
      titulo: 'Cuenta vinculada',
      texto: 'Ya puedes conversar con KAI.\n$correo',
    );
  }

  Future<bool> _confirmarBorrado() async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('¿Borrar tu cuenta?'),
          content: const Text(
            'Se borran tu cuenta de KAI y tus datos del servidor. No se puede deshacer.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Borrar'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _elegirComoAsistente() async {
    _mostrar(await ejecutarAccion('ajustes_asistente', {}));
  }

  @override
  void dispose() {
    _alVolver.dispose();
    _voz.cancel();
    _habla.callar();
    super.dispose();
  }

  Future<void> _alternar() async {
    if (_escuchando) {
      await _voz.stop();
      return;
    }
    try {
      _turno++;
      await _habla.callar(); // para que no se escuche a sí misma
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
    String? enVoz;
    if (respuesta == null && hayServidor) {
      _mostrar('Pensando…');
      // La primera pregunta puede abrir el inicio de sesión: también se avisa.
      final antes = await cuentaGoogle();
      final dada = await _cerebro.preguntar(texto);
      final ahora = await cuentaGoogle();
      if (antes == null && ahora != null) _avisarVinculada(ahora);
      if (!mounted || turno != _turno) return;
      respuesta = dada.texto;
      enVoz = dada.enVoz;
    }
    respuesta ??= 'Te escuché decir: $texto. Todavía no sé hacer eso.';
    _mostrar(respuesta);
    try {
      await _habla.decir(enVoz ?? respuesta, await vozElegida());
    } finally {
      if (turno == _turno) await pausarEscucha(false);
    }
    // Si KAI preguntó algo, se queda escuchando la respuesta.
    if (mounted && turno == _turno && respuesta.trimRight().endsWith('?')) {
      await _alternar();
    }
  }

  void _alCambiarEstado(String estado) {
    if (!mounted || estado == SpeechToText.listeningStatus) return;
    // Si oyó algo, la escucha se reanuda al contestar.
    if (_oido.isEmpty) pausarEscucha(false);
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
    return Scaffold(
      backgroundColor: lienzo,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: LayoutBuilder(
          builder: (context, espacio) {
            final boton = (espacio.biggest.shortestSide * 0.24).clamp(
              80.0,
              160.0,
            );
            return espacio.maxWidth > espacio.maxHeight
                ? _enHorizontal(context, boton)
                : _enVertical(context, boton, espacio.maxHeight);
          },
        ),
      ),
    );
  }

  Widget _enVertical(BuildContext context, double boton, double alto) => Stack(
    fit: StackFit.expand,
    children: [
      Center(child: _microfono(boton)),
      SafeArea(
        child: Align(alignment: Alignment.topCenter, child: _cabecera(context)),
      ),
      Padding(
        // La mitad de abajo, desde el borde de las ondas del micrófono, que
        // está al centro.
        padding: EdgeInsets.only(top: alto / 2 + boton + 8),
        child: SafeArea(top: false, child: _panel(context)),
      ),
    ],
  );

  Widget _enHorizontal(BuildContext context, double boton) => Row(
    children: [
      Expanded(child: Center(child: _microfono(boton))),
      Expanded(
        child: SafeArea(
          left: false,
          child: Column(
            children: [
              _cabecera(context),
              Expanded(child: _panel(context)),
            ],
          ),
        ),
      ),
    ],
  );

  /// Las letras arriba y el interruptor abajo; lo que no cabe se encoge.
  Widget _panel(BuildContext context) => LayoutBuilder(
    builder: (_, espacio) {
      // En pantallas anchas las tarjetas no pasan de 560.
      final lado = ((espacio.maxWidth - 560) / 2).clamp(16.0, double.infinity);
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: lado),
        child: Column(
          children: [
            Expanded(child: Cabe(child: _letras(context))),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: espacio.maxHeight * 0.45),
              child: Cabe(
                alineacion: Alignment.bottomCenter,
                child: _manosLibresTarjeta(),
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _cabecera(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 592),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.asset(
              'lib/assets/img/logo.webp',
              width: 44,
              height: 44,
              excludeFromSemantics: true,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'KAI',
              style: Theme.of(
                context,
              ).textTheme.titleLarge!.copyWith(fontSize: 28),
            ),
          ),
          IconButton(
            onPressed: _cambiarVoz,
            color: Colors.black,
            tooltip: 'Cambiar la voz de KAI',
            icon: const Icon(Icons.record_voice_over),
          ),
          IconButton(
            onPressed: _cuenta,
            color: Colors.black,
            tooltip: 'Cuenta de Google',
            icon: const Icon(Icons.account_circle_outlined),
          ),
          IconButton(
            onPressed: _elegirComoAsistente,
            color: Colors.black,
            tooltip: 'Usar KAI como asistente del teléfono',
            icon: const Icon(Icons.assistant),
          ),
        ],
      ),
    ),
  );

  Widget _microfono(double lado) =>
      BotonMicrofono(lado: lado, escuchando: _escuchando, alPulsar: _alternar);

  Widget _letras(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          spacing: 12,
          children: [
            if (_oido.isNotEmpty)
              Text(
                '“$_oido”',
                style: estilos.titleMedium!.copyWith(color: textoSecundario),
                textAlign: TextAlign.center,
              ),
            Semantics(
              liveRegion: true,
              child: Text(
                _respuesta,
                style: estilos.headlineSmall!.copyWith(fontSize: 20),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _manosLibresTarjeta() => Card(
    child: SwitchListTile(
      title: const Text('Esperar «oye KAI»'),
      subtitle: const Text('También con la app cerrada. Gasta más batería.'),
      value: _manosLibres,
      onChanged: _cambiarEscucha,
    ),
  );
}
