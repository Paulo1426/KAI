import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/acciones.dart';
import '../services/voces.dart';
import '../widgets/cabe.dart';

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
  final _habla = Habla();
  int _elegida = 0;
  int? _esperando; // la voz que se está pidiendo
  bool _sinConexion = false;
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
    _habla.callar();
    super.dispose();
  }

  Future<void> _probar(Voz voz) async {
    setState(() {
      _elegida = voz.index;
      _esperando = voz.index;
      _sinConexion = false;
    });
    final deKai = await _habla.decir(
      'Hola, soy KAI. Así suena mi voz.',
      voz,
      alSonar: () {
        if (mounted) setState(() => _esperando = null);
      },
    );
    if (!mounted || _elegida != voz.index) return;
    setState(() {
      _esperando = null;
      _sinConexion = !deKai;
    });
  }

  Future<void> _continuar() async {
    setState(() => _guardando = true);
    await _habla.callar();
    if (!widget.soloVoz) await pedirPermisos();
    final preferencias = await SharedPreferences.getInstance();
    await preferencias.setInt(claveVoz, _elegida);
    await preferencias.setBool(claveConfigurado, true);
    if (mounted) widget.alTerminar(context);
  }

  Widget _permiso(IconData icono, String nombre, String paraQue) => ListTile(
    dense: true,
    visualDensity: VisualDensity.compact,
    leading: Icon(icono),
    title: Text(nombre),
    subtitle: Text(paraQue),
  );

  Widget _columna(List<Widget> hijos) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: hijos,
  );

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    final voces = [
      Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Image.asset(
            'lib/assets/img/logo.webp',
            height: 72,
            semanticLabel: 'Logo de KAI',
          ),
        ),
      ),
      Text('Elige mi voz', style: estilos.titleLarge),
      const Text('Tócala para escucharla.'),
      for (final voz in Voz.values)
        Card(
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            selected: _elegida == voz.index,
            leading: Icon(
              _elegida == voz.index
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
            ),
            title: Text(voz == Voz.hombre ? 'Voz masculina' : 'Voz femenina'),
            subtitle: Text(
              voz == Voz.hombre ? 'Serena y formal' : 'Ágil y directa',
            ),
            trailing: _esperando == voz.index
                ? const SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Preparando la voz',
                    ),
                  )
                : const Icon(Icons.volume_up),
            onTap: () => _probar(voz),
          ),
        ),
      if (_sinConexion)
        Semantics(
          liveRegion: true,
          child: Text(
            'Sin conexión con KAI: esa fue la voz del teléfono.',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
    ];
    final resto = [
      if (!widget.soloVoz) ...[
        const SizedBox(height: 8),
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
      const SizedBox(height: 12),
      FilledButton(
        onPressed: _guardando ? null : _continuar,
        child: Text(widget.soloVoz ? 'Guardar' : 'Continuar'),
      ),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.soloVoz ? 'Voz de KAI' : 'Bienvenido a KAI'),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, espacio) {
            // Acostado: voces a un lado y permisos al otro.
            final dosColumnas =
                !widget.soloVoz && espacio.maxWidth > espacio.maxHeight;
            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: dosColumnas ? 960 : 600),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Cabe(
                    child: dosColumnas
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 24,
                            children: [
                              Expanded(child: _columna(voces)),
                              Expanded(child: _columna(resto)),
                            ],
                          )
                        : _columna([...voces, ...resto]),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
