import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../tema.dart';

/// El video en bucle del fondo, centrado y fundido con la noche.
class AgujeroNegro extends StatefulWidget {
  const AgujeroNegro({super.key});

  @override
  State<AgujeroNegro> createState() => _AgujeroNegroState();
}

class _AgujeroNegroState extends State<AgujeroNegro> {
  final _video = VideoPlayerController.asset(
    'lib/assets/video/agujero.mp4',
    // Que no corte la música ni la voz de KAI.
    videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
  );
  bool _listo = false;
  bool _quieto = false; // el teléfono pide reducir animaciones

  @override
  void initState() {
    super.initState();
    _preparar();
  }

  Future<void> _preparar() async {
    try {
      await _video.initialize();
      await _video.setVolume(0);
      await _video.setLooping(true);
      if (!mounted) return;
      setState(() => _listo = true);
      _moverONo();
    } catch (e) {
      debugPrint('Fondo: $e'); // queda el fondo oscuro
    }
  }

  void _moverONo() => _quieto ? _video.pause() : _video.play();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _quieto = MediaQuery.disableAnimationsOf(context);
    if (_listo) _moverONo();
  }

  @override
  void dispose() {
    _video.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_listo) return const SizedBox.shrink();
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (_, espacio) {
          // Algo más ancho que la pantalla, sin comerse todo el alto.
          final proporcion = _video.value.aspectRatio;
          final ancho = math.min(
            espacio.maxWidth * 1.2,
            espacio.maxHeight * 0.9 * proporcion,
          );
          final alto = ancho / proporcion;
          // Mínimos y máximos iguales: si no, hereda como mínimo el alto de la
          // pantalla, que es mayor que el del video.
          return OverflowBox(
            minWidth: ancho,
            maxWidth: ancho,
            minHeight: alto,
            maxHeight: alto,
            child: Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.none,
              children: [
                VideoPlayer(_video),
                // Sobresale para tapar la línea que deja el borde del video.
                Positioned(
                  left: -2,
                  top: -2,
                  right: -2,
                  bottom: -2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      // Los bordes se funden, también cuando se ven (tablets).
                      gradient: RadialGradient(
                        radius: 0.55,
                        colors: [
                          noche.withValues(alpha: 0),
                          noche.withValues(alpha: 0),
                          noche,
                        ],
                        stops: const [0, 0.66, 0.9],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
