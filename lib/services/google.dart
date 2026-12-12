import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'cerebro.dart' show hayServidor;

/// El ID de cliente "web" de Google Cloud; Android lo exige para iniciar sesión.
const _clienteWeb = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');
const _alcance = 'https://www.googleapis.com/auth/calendar.events';
const _api = 'https://www.googleapis.com/calendar/v3/calendars/primary/events';
const _claveCorreo = 'google_correo';

Future<void>? _iniciado;
Future<void> _iniciar() => _iniciado ??= GoogleSignIn.instance.initialize(
  serverClientId: _clienteWeb.isEmpty ? null : _clienteWeb,
);

/// El correo de la cuenta conectada, o null si no hay ninguna.
Future<String?> cuentaGoogle() async =>
    (await SharedPreferences.getInstance()).getString(_claveCorreo);

/// Abre el inicio de sesión de Google, pide permiso para el calendario y entra
/// con esa misma cuenta al servidor. Devuelve el correo, o null si el usuario
/// no terminó.
Future<String?> conectarGoogle() async {
  if (_clienteWeb.isEmpty) throw StateError('Falta GOOGLE_SERVER_CLIENT_ID.');
  await _iniciar();
  try {
    final cuenta = await GoogleSignIn.instance.authenticate(
      scopeHint: [_alcance],
    );
    final permiso = await cuenta.authorizationClient.authorizeScopes([
      _alcance,
    ]);
    final idToken = cuenta.authentication.idToken;
    if (hayServidor) {
      if (idToken == null) return null;
      await Supabase.instance.client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: permiso.accessToken,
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
  if (hayServidor) await Supabase.instance.client.auth.signOut();
  await (await SharedPreferences.getInstance()).remove(_claveCorreo);
}

Future<String?> _token() async {
  await _iniciar();
  final auth = await GoogleSignIn.instance.authorizationClient
      .authorizationForScopes([_alcance]);
  return auth?.accessToken;
}

/// Pide algo al calendario de Google. Si no hay cuenta conectada la pide en
/// ese momento; devuelve la frase de error si no se pudo.
Future<({dynamic datos, String? error})> _pedir(
  Future<http.Response> Function(Map<String, String> cabeceras) llamada,
) async {
  var token = await cuentaGoogle() == null ? null : await _token();
  if (token == null) {
    if (await conectarGoogle() == null) {
      return (datos: null, error: 'No conecté tu cuenta de Google.');
    }
    token = await _token();
    if (token == null) {
      return (datos: null, error: 'No tengo permiso para tu calendario.');
    }
  }
  final res = await llamada({
    'Authorization': 'Bearer $token',
    'Content-Type': 'application/json',
  }).timeout(const Duration(seconds: 15));
  if (res.statusCode != 200) {
    debugPrint('Calendario ${res.statusCode}: ${res.body}');
    return (datos: null, error: 'Google no me dejó usar tu calendario.');
  }
  return (datos: jsonDecode(res.body), error: null);
}

/// Los eventos del [dia] según el calendario de Google, dichos en voz alta.
Future<String> agendaGoogle(DateTime dia, {DateTime? ahora}) async {
  final inicio = DateTime(dia.year, dia.month, dia.day);
  final r = await _pedir(
    (h) => http.get(
      Uri.parse(_api).replace(
        queryParameters: {
          'timeMin': inicio.toUtc().toIso8601String(),
          'timeMax': inicio
              .add(const Duration(days: 1))
              .toUtc()
              .toIso8601String(),
          'singleEvents': 'true',
          'orderBy': 'startTime',
          'maxResults': '10',
        },
      ),
      headers: h,
    ),
  );
  if (r.error != null) return r.error!;
  return frasesAgenda((r.datos['items'] as List?) ?? [], inicio, ahora: ahora);
}

/// Crea un evento de [duracion] minutos desde [inicio] en el calendario.
Future<String> crearEvento(String titulo, DateTime inicio, int duracion) async {
  final r = await _pedir(
    (h) => http.post(
      Uri.parse(_api),
      headers: h,
      body: jsonEncode({
        'summary': titulo,
        'start': {'dateTime': inicio.toUtc().toIso8601String()},
        'end': {
          'dateTime': inicio
              .add(Duration(minutes: duracion))
              .toUtc()
              .toIso8601String(),
        },
      }),
    ),
  );
  return r.error ?? 'Listo, agendé $titulo.';
}

/// La frase de la agenda: "Hoy tienes 2 eventos: Dentista a las 5..." El
/// calendario trae lo que el usuario escribió; la frase se queda en la pantalla.
String frasesAgenda(List items, DateTime dia, {DateTime? ahora}) {
  final hoy = ahora ?? DateTime.now();
  final cuando = DateTime(
    dia.year,
    dia.month,
    dia.day,
  ).difference(DateTime(hoy.year, hoy.month, hoy.day)).inDays;
  final nombre = switch (cuando) {
    0 => 'Hoy',
    1 => 'Mañana',
    _ => 'Ese día',
  };
  if (items.isEmpty) return '$nombre no tienes eventos.';
  final partes = [
    for (final e in items.cast<Map>())
      () {
        final titulo = (e['summary'] as String?) ?? 'Sin título';
        final inicio = (e['start'] as Map?)?['dateTime'] as String?;
        if (inicio == null) return '$titulo, todo el día';
        final t = DateTime.parse(inicio).toLocal();
        return '$titulo a las ${t.hour % 12 == 0 ? 12 : t.hour % 12}'
            '${t.minute == 0 ? '' : ':${t.minute.toString().padLeft(2, '0')}'}';
      }(),
  ];
  return '$nombre tienes ${items.length} '
      '${items.length == 1 ? 'evento' : 'eventos'}: ${partes.join('; ')}.';
}
