import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/acciones.dart';
import '../services/voces.dart';

const claveConfigurado = 'configurado';

/// Primera vez: elegir voz y dar permisos. Con [soloVoz] solo cambia la voz.
class BienvenidaScreen extends StatefulWidget {
  const BienvenidaScreen({
    super.key,
    this.soloVoz = false,
    required this.alTerminar,
  });

  final bool soloVoz;
  final void Function(BuildContext context) alTerminar;

  @override
  State<BienvenidaScreen> createState() => _BienvenidaScreenState();
}

class _BienvenidaScreenState extends State<BienvenidaScreen> {
  final _habla = FlutterTts();
  int _elegida = 0;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _elegida = p.getInt(claveVoz) == 1 ? 1 : 0);
    });
  }

  @override
  void dispose() {
    _habla.stop();
    super.dispose();
  }

  Future<void> _probar(int i) async {
    setState(() => _elegida = i);
    await _habla.stop();
    final voces = await vocesDelTelefono(_habla);
    await aplicarVoz(_habla, voces[i]);
    await _habla.speak('Hola, soy KAI. Así suena mi voz.');
  }

  Future<void> _continuar() async {
    setState(() => _guardando = true);
    await _habla.stop();
    if (!widget.soloVoz) await pedirPermisos();
    final preferencias = await SharedPreferences.getInstance();
    await preferencias.setInt(claveVoz, _elegida);
    await preferencias.setBool(claveConfigurado, true);
    if (mounted) widget.alTerminar(context);
  }

  Widget _permiso(IconData icono, String nombre, String paraQue) => ListTile(
    leading: Icon(icono),
    title: Text(nombre),
    subtitle: Text(paraQue),
  );

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.soloVoz ? 'Voz de KAI' : 'Bienvenido a KAI'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Elige mi voz', style: estilos.titleLarge),
            const Text('Tócala para escucharla.'),
            for (var i = 0; i < 2; i++)
              ListTile(
                selected: _elegida == i,
                leading: Icon(
                  _elegida == i
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                ),
                title: Text('Voz ${i + 1}'),
                trailing: const Icon(Icons.volume_up),
                onTap: () => _probar(i),
              ),
            if (!widget.soloVoz) ...[
              const SizedBox(height: 24),
              Text('Permisos', style: estilos.titleLarge),
              const Text('Al continuar, el teléfono te preguntará por cada uno.'),
              _permiso(Icons.mic, 'Micrófono', 'Para escucharte.'),
              _permiso(
                Icons.contacts,
                'Contactos',
                'Para llamar a alguien por su nombre.',
              ),
              _permiso(
                Icons.notifications,
                'Notificaciones',
                'Para avisarte cuando espero «oye KAI».',
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _guardando ? null : _continuar,
              child: Text(widget.soloVoz ? 'Guardar' : 'Continuar'),
            ),
          ],
        ),
      ),
    );
  }
}
