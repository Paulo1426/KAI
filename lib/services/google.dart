import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'cerebro.dart' show hayServidor;

/// El ID de cliente "web" de Google Cloud; Android lo exige para iniciar sesión.
const _clienteWeb = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');
const _claveCorreo = 'google_correo';

Future<void>? _iniciado;
Future<void> _iniciar() => _iniciado ??= GoogleSignIn.instance.initialize(
  serverClientId: _clienteWeb.isEmpty ? null : _clienteWeb,
);

/// El correo de la cuenta conectada, o null si no hay ninguna.
Future<String?> cuentaGoogle() async =>
    (await SharedPreferences.getInstance()).getString(_claveCorreo);

/// Abre el inicio de sesión de Google y entra al servidor con esa cuenta. Solo
/// pide quién eres (correo y nombre), nada de tus datos. Devuelve el correo, o
/// null si el usuario no terminó.
Future<String?> conectarGoogle() async {
  if (_clienteWeb.isEmpty) throw StateError('Falta GOOGLE_SERVER_CLIENT_ID.');
  await _iniciar();
  try {
    final cuenta = await GoogleSignIn.instance.authenticate();
    final idToken = cuenta.authentication.idToken;
    if (hayServidor) {
      if (idToken == null) return null;
      await Supabase.instance.client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      );
    }
    await (await SharedPreferences.getInstance()).setString(
      _claveCorreo,
      cuenta.email,
    );
    return cuenta.email;
  } on GoogleSignInException catch (e) {
    debugPrint('Google: $e');
    return null;
  }
}

Future<void> desconectarGoogle() async {
  await _iniciar();
  await GoogleSignIn.instance.signOut();
  if (hayServidor) {
    try {
      await Supabase.instance.client.auth.signOut();
    } on AuthException catch (e) {
      debugPrint('Cerrar sesión: $e'); // la sesión local ya se limpió
    }
  }
  await (await SharedPreferences.getInstance()).remove(_claveCorreo);
}

/// Borra la cuenta de KAI y sus datos del servidor, quita el acceso de KAI a la
/// cuenta de Google y cierra la sesión.
Future<void> borrarCuenta() async {
  if (hayServidor) {
    await Supabase.instance.client.functions
        .invoke('borrar_cuenta')
        .timeout(const Duration(seconds: 15));
  }
  await _iniciar();
  try {
    await GoogleSignIn.instance.disconnect();
  } on GoogleSignInException catch (e) {
    debugPrint('Quitar acceso: $e'); // la cuenta de KAI ya está borrada
  }
  await desconectarGoogle();
}
