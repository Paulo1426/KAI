import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/acciones.dart';
import '../services/voces.dart';
import '../tema.dart';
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

  Widget _permiso(
    BuildContext context,
    IconData icono,
    String nombre,
    String paraQue,
  ) {
    final estilos = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        spacing: 12,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: bordeFino),
            ),
            child: Icon(icono, size: 20),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nombre, style: estilos.bodyLarge),
                Text(
                  paraQue,
                  style: estilos.bodyMedium!.copyWith(color: textoSecundario),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Una voz como vista previa 4:3, con su nombre debajo.
  Widget _vozTile(BuildContext context, Voz voz) {
    final estilos = Theme.of(context).textTheme;
    final elegida = _elegida == voz.index;
    final hombre = voz == Voz.hombre;
    return Expanded(
      child: Semantics(
        button: true,
        selected: elegida,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => _probar(voz),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 4 / 3,
                child: Container(
                  decoration: BoxDecoration(
                    color: vitrina,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: elegida ? accion : borde,
                      width: elegida ? 2 : 1,
                    ),
                  ),
                  child: Stack(
                    children: [
                      Center(
                        child: _esperando == voz.index
                            ? const SizedBox.square(
                                dimension: 28,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  semanticsLabel: 'Preparando la voz',
                                ),
                              )
                            : const Icon(Icons.volume_up_outlined, size: 32),
                      ),
                      if (elegida)
                        const Positioned(
                          top: 8,
                          right: 8,
                          child: Icon(Icons.check_circle, size: 20),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                hombre ? 'Voz masculina' : 'Voz femenina',
                style: estilos.titleMedium!.copyWith(fontSize: 16),
              ),
              Text(
                hombre ? 'Serena y formal' : 'Ágil y directa',
                style: estilos.bodyMedium!.copyWith(color: textoSecundario),
              ),
            ],
          ),
        ),
      ),
    );
  }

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
          borderRadius: BorderRadius.circular(18),
          child: Image.asset(
            'lib/assets/img/logo.webp',
            height: 64,
            semanticLabel: 'Logo de KAI',
          ),
        ),
      ),
      const SizedBox(height: 12),
      Text(
        'Elige mi voz',
        textAlign: TextAlign.center,
        style: letra(28, 32, 600, -0.035).copyWith(color: Colors.black),
      ),
      Text(
        'Tócala para escucharla.',
        textAlign: TextAlign.center,
        style: letra(16, 24, 400, -0.02).copyWith(color: textoSecundario),
      ),
      const SizedBox(height: 16),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [_vozTile(context, Voz.hombre), _vozTile(context, Voz.mujer)],
      ),
      if (_sinConexion)
        Semantics(
          liveRegion: true,
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              'Sin conexión con KAI: esa fue la voz del teléfono.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ),
    ];
    final resto = [
      if (!widget.soloVoz) ...[
        const SizedBox(height: 16),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Permisos', style: estilos.titleMedium),
                Text(
                  'Al continuar, el teléfono te preguntará por cada uno.',
                  style: estilos.bodyMedium!.copyWith(color: textoSecundario),
                ),
                const SizedBox(height: 8),
                _permiso(
                  context,
                  Icons.mic_none,
                  'Micrófono',
                  'Para escucharte.',
                ),
                _permiso(
                  context,
                  Icons.contacts_outlined,
                  'Contactos',
                  'Para llamar a alguien por su nombre.',
                ),
                _permiso(
                  context,
                  Icons.event_outlined,
                  'Calendario',
                  'Para decirte qué tienes agendado.',
                ),
                _permiso(
                  context,
                  Icons.notifications_none,
                  'Notificaciones',
                  'Para avisarte cuando espero «oye KAI».',
                ),
              ],
            ),
          ),
        ),
      ],
      const SizedBox(height: 16),
      FilledButton(
        onPressed: _guardando ? null : _continuar,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 6,
          children: [
            Flexible(child: Text(widget.soloVoz ? 'Guardar' : 'Continuar')),
            const Icon(Icons.arrow_forward, size: 18),
          ],
        ),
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
                  padding: const EdgeInsets.all(16),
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
