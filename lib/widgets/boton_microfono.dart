import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tema.dart';

/// El botón de hablar: círculo naranja con un micrófono dibujado y ondas
/// suaves alrededor. Al escuchar pasa a carbón, con barras que laten.
class BotonMicrofono extends StatefulWidget {
  const BotonMicrofono({
    super.key,
    required this.lado,
    required this.escuchando,
    required this.alPulsar,
  });

  final double lado;
  final bool escuchando;
  final VoidCallback alPulsar;

  @override
  State<BotonMicrofono> createState() => _BotonMicrofonoState();
}

class _BotonMicrofonoState extends State<BotonMicrofono>
    with SingleTickerProviderStateMixin {
  late final _reloj = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ajustar();
  }

  @override
  void didUpdateWidget(BotonMicrofono anterior) {
    super.didUpdateWidget(anterior);
    _ajustar();
  }

  // Sin movimiento si el usuario lo pidió en los ajustes del teléfono.
  void _ajustar() {
    if (widget.escuchando && !MediaQuery.disableAnimationsOf(context)) {
      if (!_reloj.isAnimating) _reloj.repeat();
    } else {
      _reloj.stop();
      _reloj.value = 0;
    }
  }

  @override
  void dispose() {
    _reloj.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lado = widget.lado;
    final escuchando = widget.escuchando;
    final mensaje = escuchando ? 'Dejar de escuchar' : 'Hablar';
    return SizedBox.square(
      dimension: lado,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Las ondas son adorno: no cuentan para el lector de pantalla.
          ExcludeSemantics(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _reloj,
                builder: (_, _) => Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    for (final (i, (tam, alfa)) in [
                      (2.0, 0.07),
                      (1.6, 0.12),
                      (1.25, 0.2),
                    ].indexed)
                      Transform.scale(
                        scale:
                            1 +
                            (escuchando
                                ? 0.08 *
                                      math.sin(
                                        2 * math.pi * (_reloj.value + i * 0.2),
                                      )
                                : 0),
                        // Sin límite de tamaño: las ondas sobresalen del botón.
                        child: OverflowBox(
                          minWidth: lado * tam,
                          maxWidth: lado * tam,
                          minHeight: lado * tam,
                          maxHeight: lado * tam,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: (escuchando ? accion : naranja).withValues(
                                alpha: escuchando ? alfa * 0.8 : alfa,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Tooltip(
            message: mensaje,
            child: Semantics(
              button: true,
              label: mensaje,
              excludeSemantics: true,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: (escuchando ? accion : naranja).withValues(
                        alpha: 0.6,
                      ),
                      blurRadius: 40,
                      offset: const Offset(0, 18),
                      spreadRadius: -22,
                    ),
                  ],
                ),
                child: Material(
                  color: escuchando ? accion : naranja,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: widget.alPulsar,
                    child: SizedBox.square(
                      dimension: lado,
                      child: CustomPaint(
                        painter: _Glifo(
                          escuchando: escuchando,
                          fase: _reloj,
                          color: escuchando ? Colors.white : tintaCalida,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// El dibujo del botón: un micrófono, o cinco barras si está escuchando.
class _Glifo extends CustomPainter {
  _Glifo({required this.escuchando, required this.fase, required this.color})
    : super(repaint: fase);

  final bool escuchando;
  final Animation<double> fase;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width * 0.5; // el dibujo ocupa la mitad del botón
    canvas.translate((size.width - s) / 2, (size.height - s) / 2);
    final trazo = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    if (escuchando) {
      trazo.strokeWidth = s * 0.11;
      for (var i = 0; i < 5; i++) {
        final alto =
            const [0.35, 0.6, 0.9, 0.6, 0.35][i] *
            s *
            (0.65 + 0.35 * math.sin(2 * math.pi * (fase.value + i * 0.15)));
        final x = s * (0.1 + 0.2 * i);
        canvas.drawLine(
          Offset(x, (s - alto) / 2),
          Offset(x, (s + alto) / 2),
          trazo,
        );
      }
      return;
    }
    canvas.drawRRect(
      RRect.fromLTRBR(
        0.34 * s,
        0.04 * s,
        0.66 * s,
        0.56 * s,
        Radius.circular(0.16 * s),
      ),
      Paint()..color = color,
    );
    trazo.strokeWidth = s * 0.08;
    canvas.drawPath(
      Path()
        ..moveTo(0.2 * s, 0.4 * s)
        ..arcToPoint(
          Offset(0.8 * s, 0.4 * s),
          radius: Radius.circular(0.3 * s),
          clockwise: false,
        )
        ..moveTo(0.5 * s, 0.7 * s)
        ..lineTo(0.5 * s, 0.9 * s)
        ..moveTo(0.36 * s, 0.9 * s)
        ..lineTo(0.64 * s, 0.9 * s),
      trazo,
    );
  }

  @override
  bool shouldRepaint(_Glifo anterior) =>
      anterior.escuchando != escuchando || anterior.color != color;
}
