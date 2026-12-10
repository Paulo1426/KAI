import 'package:flutter/material.dart';

/// Muestra [child] entero, sin desplazamiento: si no cabe, lo encoge.
class Cabe extends StatelessWidget {
  const Cabe({
    super.key,
    this.alineacion = Alignment.topCenter,
    required this.child,
  });

  final Alignment alineacion;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, espacio) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alineacion,
      child: SizedBox(width: espacio.maxWidth, child: child),
    ),
  );
}
