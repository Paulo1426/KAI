import 'package:flutter/material.dart';

import '../tema.dart';

/// Aviso grande y centrado de que la cuenta se vinculó, se desconectó o se borró.
Future<void> avisarCuenta(
  BuildContext context, {
  required IconData icono,
  required String titulo,
  required String texto,
  bool destacado = false,
}) => showDialog<void>(
  context: context,
  builder: (c) => AlertDialog(
    // Solo se desplaza si no cabe de otro modo: letra enorme en pantalla mínima.
    scrollable: true,
    icon: CircleAvatar(
      radius: 32,
      backgroundColor: destacado ? naranja : accion,
      foregroundColor: destacado ? tintaCalida : Colors.white,
      child: Icon(icono, size: 36),
    ),
    title: Text(titulo, textAlign: TextAlign.center),
    content: Text(texto, textAlign: TextAlign.center),
    actionsAlignment: MainAxisAlignment.center,
    actions: [
      FilledButton(
        onPressed: () => Navigator.pop(c),
        child: const Text('Entendido'),
      ),
    ],
  ),
);
