import 'package:flutter/material.dart';

import '../models/habito.dart';
import '../models/nutricion.dart';
import '../services/notificaciones.dart';
import '../services/nutricion_almacen.dart';
import '../utils/habitos.dart';
import '../utils/nutricion.dart';

/// Editor del menú de un día de la semana.
class MenuDiaScreen extends StatefulWidget {
  final int dia; // 1 = lunes ... 7 = domingo

  const MenuDiaScreen({super.key, required this.dia});

  @override
  State<MenuDiaScreen> createState() => _MenuDiaScreenState();
}

class _MenuDiaScreenState extends State<MenuDiaScreen> {
  final _almacen = AlmacenNutricion();
  List<Comida> _comidas = [];
  ConfigNutricion _config = const ConfigNutricion();
  bool _cargando = true;

  bool get _libre => _config.diasLibres.contains(widget.dia);

  List<Comida> get _delDia => _comidas
      .where((c) => c.dia == widget.dia && c.hasta == null)
      .toList()
    ..sort((a, b) => a.horaMin.compareTo(b.horaMin));

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final comidas = await _almacen.cargarComidas();
    final config = await _almacen.cargarConfig();
    if (!mounted) return;
    setState(() {
      _comidas = comidas;
      _config = config;
      _cargando = false;
    });
  }

  Future<void> _guardar(List<Comida> lista) async {
    setState(() => _comidas = lista);
    await _almacen.guardarComidas(lista);
    Notificaciones.instancia.reprogramarRecordatoriosComidas();
  }

  Future<void> _agregar() async {
    final datos = await showDialog<_DatosComida>(
      context: context,
      builder: (_) => const _DialogoComida(),
    );
    if (datos == null) return;
    await _guardar([
      ..._comidas,
      Comida(
        id: nuevoIdComida(),
        dia: widget.dia,
        nombre: datos.nombre,
        horaMin: datos.horaMin,
        descripcion: datos.descripcion,
        recordar: datos.recordar,
        antesMin: datos.antesMin,
        desde: claveFecha(DateTime.now()),
      ),
    ]);
  }

  Future<void> _editar(Comida c) async {
    final datos = await showDialog<_DatosComida>(
      context: context,
      builder: (_) => _DialogoComida(comida: c),
    );
    if (datos == null) return;
    await _guardar(
      _comidas
          .map((x) => x.id == c.id
              ? x.conCambios(
                  nombre: datos.nombre,
                  horaMin: datos.horaMin,
                  descripcion: datos.descripcion,
                  recordar: datos.recordar,
                  antesMin: datos.antesMin,
                )
              : x)
          .toList(),
    );
  }

  Future<void> _eliminar(Comida c) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Eliminar comida?'),
        content: Text('Se quitará "${c.nombre}" de este día. Tus registros anteriores se conservan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;
    final lista = _comidas.where((x) => x.id != c.id).toList();
    final baja = darDeBaja(c);
    if (baja != null) lista.add(baja);
    await _guardar(lista);
  }

  Future<void> _tipicas() async {
    final hoy = claveFecha(DateTime.now());
    const plantilla = [
      ('Desayuno', 480, false),
      ('Colación', 660, true),
      ('Comida', 870, false),
      ('Colación', 1050, true),
      ('Cena', 1230, false),
    ];
    await _guardar([
      ..._comidas,
      for (final (nombre, hora, recordar) in plantilla)
        Comida(
          id: nuevoIdComida(),
          dia: widget.dia,
          nombre: nombre,
          horaMin: hora,
          recordar: recordar,
          desde: hoy,
        ),
    ]);
  }

  Future<void> _alternarLibre(bool valor) async {
    final dias = [..._config.diasLibres]..remove(widget.dia);
    if (valor) dias.add(widget.dia);
    final nueva = _config.copyWith(diasLibres: dias);
    setState(() => _config = nueva);
    await _almacen.guardarConfig(nueva);
    Notificaciones.instancia.reprogramarRecordatoriosComidas();
  }

  Future<void> _copiarA() async {
    final origen = _delDia;
    if (origen.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Este día no tiene comidas para copiar')),
      );
      return;
    }
    final destinos = await showDialog<Set<int>>(
      context: context,
      builder: (_) => _DialogoCopiar(origen: widget.dia),
    );
    if (destinos == null || destinos.isEmpty) return;

    final hoy = claveFecha(DateTime.now());
    var lista = [..._comidas];
    for (final d in destinos) {
      // El menú actual de ese día se da de baja y se reemplaza por la copia
      lista = darDeBajaDia(lista, d);
      for (final c in origen) {
        lista.add(Comida(
          id: nuevoIdComida(),
          dia: d,
          nombre: c.nombre,
          horaMin: c.horaMin,
          descripcion: c.descripcion,
          recordar: c.recordar,
          antesMin: c.antesMin,
          desde: hoy,
        ));
      }
    }

    // Los días a los que se copió dejan de ser libres
    final nueva = _config.copyWith(
      diasLibres: _config.diasLibres.where((d) => !destinos.contains(d)).toList(),
    );
    setState(() => _config = nueva);
    await _almacen.guardarConfig(nueva);
    await _guardar(lista);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Menú copiado')),
    );
  }

  Widget _tarjeta(Comida c) {
    final tema = Theme.of(context);
    final descripcion = c.descripcion.trim();
    return Card(
      child: ListTile(
        onTap: () => _editar(c),
        title: Text('${horaTexto(c.horaMin)} · ${c.nombre}'),
        subtitle: descripcion.isEmpty
            ? null
            : Text(descripcion, maxLines: 3, overflow: TextOverflow.ellipsis),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (c.recordar)
              Icon(Icons.notifications_active_outlined,
                  size: 18, color: tema.colorScheme.secondary),
            IconButton(
              tooltip: 'Eliminar',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _eliminar(c),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final libre = _libre;
    final delDia = _delDia;

    return Scaffold(
      appBar: AppBar(
        title: Text('Menú del ${nombreDiaSemana(widget.dia)}'),
        actions: [
          IconButton(
            tooltip: 'Copiar este día a otros',
            icon: const Icon(Icons.copy_all_outlined),
            onPressed: libre ? null : _copiarA,
          ),
        ],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                Card(
                  child: SwitchListTile(
                    title: const Text('Día libre'),
                    subtitle: const Text(
                      'Sin menú: no se registran comidas ni avisos',
                    ),
                    value: libre,
                    onChanged: _alternarLibre,
                  ),
                ),
                if (!libre) ...[
                  if (delDia.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Text(
                          'Todavía no hay comidas en este día.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ),
                  for (final c in delDia) _tarjeta(c),
                  const SizedBox(height: 8),
                  FilledButton.tonalIcon(
                    onPressed: _agregar,
                    icon: const Icon(Icons.add),
                    label: const Text('Agregar comida'),
                  ),
                  if (delDia.isEmpty)
                    TextButton(
                      onPressed: _tipicas,
                      child: const Text('Usar comidas típicas (5)'),
                    ),
                ],
                const SizedBox(height: 24),
              ],
            ),
    );
  }
}

class _DatosComida {
  final String nombre;
  final int horaMin;
  final String descripcion;
  final bool recordar;
  final int antesMin;

  const _DatosComida({
    required this.nombre,
    required this.horaMin,
    required this.descripcion,
    required this.recordar,
    required this.antesMin,
  });
}

class _DialogoComida extends StatefulWidget {
  final Comida? comida;

  const _DialogoComida({this.comida});

  @override
  State<_DialogoComida> createState() => _DialogoComidaState();
}

class _DialogoComidaState extends State<_DialogoComida> {
  late final TextEditingController _nombre =
      TextEditingController(text: widget.comida?.nombre ?? '');
  late final TextEditingController _descripcion =
      TextEditingController(text: widget.comida?.descripcion ?? '');
  late int _hora = widget.comida?.horaMin ?? 720;
  late bool _recordar = widget.comida?.recordar ?? false;
  late int _antes = widget.comida?.antesMin ?? 0;

  static const _sugerencias = ['Desayuno', 'Colación', 'Comida', 'Cena'];

  @override
  void dispose() {
    _nombre.dispose();
    _descripcion.dispose();
    super.dispose();
  }

  Future<void> _elegirHora() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _hora ~/ 60, minute: _hora % 60),
    );
    if (t == null) return;
    setState(() => _hora = t.hour * 60 + t.minute);
  }

  void _guardar() {
    final nombre = _nombre.text.trim();
    Navigator.of(context).pop(
      _DatosComida(
        nombre: nombre.isEmpty ? 'Comida' : nombre,
        horaMin: _hora,
        descripcion: _descripcion.text.trim(),
        recordar: _recordar,
        antesMin: _antes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.comida == null ? 'Nueva comida' : 'Editar comida'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              children: [
                for (final s in _sugerencias)
                  ActionChip(
                    label: Text(s),
                    onPressed: () => setState(() {
                      _nombre.text = s;
                      if (s == 'Colación') _recordar = true;
                    }),
                  ),
              ],
            ),
            TextField(
              controller: _nombre,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Nombre'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule),
              title: const Text('Hora'),
              trailing: Text(
                horaTexto(_hora),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              onTap: _elegirHora,
            ),
            TextField(
              controller: _descripcion,
              minLines: 3,
              maxLines: 8,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Qué toca comer',
                hintText: 'Opciones, porciones...',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Recordarme esta comida'),
              value: _recordar,
              onChanged: (v) => setState(() => _recordar = v),
            ),
            if (_recordar)
              Row(
                children: [
                  const Text('Avisar'),
                  const Spacer(),
                  DropdownButton<int>(
                    value: _antes,
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final m in const [0, 10, 15, 30])
                        DropdownMenuItem(
                          value: m,
                          child: Text(m == 0 ? 'A la hora' : '$m min antes'),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _antes = v);
                    },
                  ),
                ],
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _guardar, child: const Text('Guardar')),
      ],
    );
  }
}

class _DialogoCopiar extends StatefulWidget {
  final int origen;

  const _DialogoCopiar({required this.origen});

  @override
  State<_DialogoCopiar> createState() => _DialogoCopiarState();
}

class _DialogoCopiarState extends State<_DialogoCopiar> {
  final Set<int> _destinos = {};

  static const _cortos = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Copiar a...'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'El menú de esos días se reemplaza por el del ${nombreDiaSemana(widget.origen)}.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            children: [
              for (int d = 1; d <= 7; d++)
                if (d != widget.origen)
                  FilterChip(
                    label: Text(_cortos[d - 1]),
                    selected: _destinos.contains(d),
                    onSelected: (sel) => setState(() {
                      if (sel) {
                        _destinos.add(d);
                      } else {
                        _destinos.remove(d);
                      }
                    }),
                  ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _destinos.isEmpty
              ? null
              : () => Navigator.of(context).pop(_destinos),
          child: const Text('Copiar'),
        ),
      ],
    );
  }
}