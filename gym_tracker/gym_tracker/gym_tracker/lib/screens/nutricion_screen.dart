import 'package:flutter/material.dart';

import '../models/habito.dart';
import '../models/nutricion.dart';
import '../services/notificaciones.dart';
import '../services/nutricion_almacen.dart';
import '../utils/formato.dart';
import '../utils/habitos.dart';
import '../utils/nutricion.dart';
import 'menu_dia_screen.dart';

DateTime _soloFecha(DateTime f) => DateTime(f.year, f.month, f.day);

class NutricionScreen extends StatefulWidget {
  const NutricionScreen({super.key});

  @override
  State<NutricionScreen> createState() => _NutricionScreenState();
}

class _NutricionScreenState extends State<NutricionScreen> {
  final _almacen = AlmacenNutricion();

  DateTime _fecha = _soloFecha(DateTime.now());
  List<Comida> _comidas = [];
  RegistrosNutricion _registros = {};
  ConfigNutricion _config = const ConfigNutricion();
  bool _cargando = true;

  String get _clave => claveFecha(_fecha);
  bool get _esHoy => _fecha == _soloFecha(DateTime.now());

  @override
  void initState() {
    super.initState();
    AlmacenNutricion.cambios.addListener(_cargar);
    _cargar();
  }

  @override
  void dispose() {
    AlmacenNutricion.cambios.removeListener(_cargar);
    super.dispose();
  }

  Future<void> _cargar() async {
    final comidas = await _almacen.cargarComidas();
    final registros = await _almacen.cargarRegistros();
    final config = await _almacen.cargarConfig();
    if (!mounted) return;
    setState(() {
      _comidas = comidas;
      _registros = registros;
      _config = config;
      _cargando = false;
    });
  }

  void _irA(DateTime f) => setState(() => _fecha = _soloFecha(f));

  Future<void> _marcar(Comida c, EstadoComida estado) async {
    final actual = _registros[_clave]?[c.id];
    // Tocar de nuevo el estado elegido lo quita
    final nuevo =
        actual?.estado == estado ? null : RegistroComida(estado, actual?.nota ?? '');
    setState(() {
      final dia = _registros.putIfAbsent(_clave, () => {});
      if (nuevo == null) {
        dia.remove(c.id);
      } else {
        dia[c.id] = nuevo;
      }
    });
    await _almacen.guardarRegistro(_clave, c.id, nuevo);
    // Si ya registraste la comida de hoy, se cancela su aviso
    Notificaciones.instancia.reprogramarRecordatoriosComidas();
  }

  Future<void> _editarNota(Comida c, RegistroComida r) async {
    final cambio = r.estado == EstadoComida.cambie;
    final texto = await showDialog<String>(
      context: context,
      builder: (_) => _DialogoTexto(
        titulo: cambio ? 'Cambié por' : 'Nota',
        etiqueta: cambio ? '¿Qué comiste en su lugar?' : 'Nota',
        inicial: r.nota,
        lineas: 3,
      ),
    );
    if (texto == null) return;
    final nuevo = RegistroComida(r.estado, texto.trim());
    setState(() => _registros.putIfAbsent(_clave, () => {})[c.id] = nuevo);
    await _almacen.guardarRegistro(_clave, c.id, nuevo);
  }

  Future<void> _renombrarPlan() async {
    final texto = await showDialog<String>(
      context: context,
      builder: (_) => _DialogoTexto(
        titulo: 'Nombre del plan',
        etiqueta: 'Nombre',
        inicial: _config.nombrePlan,
        lineas: 1,
      ),
    );
    if (texto == null || texto.trim().isEmpty) return;
    final nueva = _config.copyWith(nombrePlan: texto.trim());
    setState(() => _config = nueva);
    await _almacen.guardarConfig(nueva);
  }

  Future<void> _alternarLibre() async {
    final dias = [..._config.diasLibres];
    final d = _fecha.weekday;
    if (dias.contains(d)) {
      dias.remove(d);
    } else {
      dias.add(d);
    }
    final nueva = _config.copyWith(diasLibres: dias);
    setState(() => _config = nueva);
    await _almacen.guardarConfig(nueva);
    Notificaciones.instancia.reprogramarRecordatoriosComidas();
  }

  Future<void> _abrirMenu() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => MenuDiaScreen(dia: _fecha.weekday)),
    );
  }

  // ------------------------------------------------------------- pantalla

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Center(child: CircularProgressIndicator());
    }

    final libre = _config.diasLibres.contains(_fecha.weekday);
    final delDia = comidasDelDia(_comidas, _config, _fecha);

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _encabezado(libre, delDia),
        _filaPlan(),
        if (libre)
          _tarjetaLibre()
        else if (delDia.isEmpty)
          _tarjetaSinMenu()
        else
          for (final c in delDia) _tarjetaComida(c),
        _tarjetaSemana(),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _encabezado(bool libre, List<Comida> delDia) {
    final tema = Theme.of(context);
    final hoy = _soloFecha(DateTime.now());
    final ayer = DateTime(hoy.year, hoy.month, hoy.day - 1);
    final titulo = _fecha == hoy
        ? 'Hoy'
        : _fecha == ayer
            ? 'Ayer'
            : mayuscula(fechaLarga(_fecha));

    final registro = _registros[_clave] ?? const <String, RegistroComida>{};
    final registradas = delDia.where((c) => registro.containsKey(c.id)).length;
    final subtitulo = libre
        ? 'Día libre'
        : delDia.isEmpty
            ? 'Sin menú para este día'
            : '$registradas de ${delDia.length} comidas registradas';

    return Row(
      children: [
        IconButton(
          tooltip: 'Día anterior',
          icon: const Icon(Icons.chevron_left),
          onPressed: () =>
              _irA(DateTime(_fecha.year, _fecha.month, _fecha.day - 1)),
        ),
        Expanded(
          child: Column(
            children: [
              Text(titulo, style: tema.textTheme.titleMedium),
              Text(subtitulo, style: tema.textTheme.bodySmall),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Día siguiente',
          icon: const Icon(Icons.chevron_right),
          onPressed: _esHoy
              ? null
              : () => _irA(DateTime(_fecha.year, _fecha.month, _fecha.day + 1)),
        ),
      ],
    );
  }

  Widget _filaPlan() {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: _renombrarPlan,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        _config.nombrePlan,
                        style: tema.textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.edit_outlined,
                        size: 14, color: tema.colorScheme.secondary),
                  ],
                ),
              ),
            ),
          ),
          TextButton.icon(
            onPressed: _abrirMenu,
            icon: const Icon(Icons.restaurant_menu, size: 18),
            label: Text('Menú del ${nombreDiaSemana(_fecha.weekday)}'),
          ),
        ],
      ),
    );
  }

  Widget _tarjetaLibre() {
    final tema = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Icon(Icons.weekend_outlined,
                size: 36, color: tema.colorScheme.primary),
            const SizedBox(height: 8),
            Text('Día libre', style: tema.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              _esHoy
                  ? 'Hoy no hay menú que seguir.'
                  : 'Ese día no hay menú que seguir.',
              style: tema.textTheme.bodySmall,
            ),
            TextButton(
              onPressed: _alternarLibre,
              child: const Text('Este día sí tiene menú'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tarjetaSinMenu() {
    final tema = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Icon(Icons.restaurant_menu,
                size: 36, color: tema.colorScheme.primary),
            const SizedBox(height: 8),
            Text(
              'Aún no hay comidas para el ${nombreDiaSemana(_fecha.weekday)}.',
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyMedium,
            ),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              onPressed: _abrirMenu,
              icon: const Icon(Icons.add),
              label: const Text('Agregar comidas'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tarjetaComida(Comida c) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final reg = _registros[_clave]?[c.id];
    final descripcion = c.descripcion.trim();

    String textoNota(RegistroComida r) {
      if (r.estado == EstadoComida.cambie) {
        return r.nota.isEmpty ? 'Agregar: cambié por...' : 'Cambié por: ${r.nota}';
      }
      return r.nota.isEmpty ? 'Agregar nota' : r.nota;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(c.nombre, style: tema.textTheme.titleMedium),
                ),
                if (c.recordar)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Icon(Icons.notifications_active_outlined,
                        size: 16, color: colores.secondary),
                  ),
                Text(horaTexto(c.horaMin), style: tema.textTheme.bodySmall),
              ],
            ),
            if (descripcion.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  descripcion,
                  style: tema.textTheme.bodyMedium?.copyWith(
                    color: colores.onSurfaceVariant,
                  ),
                ),
              ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final e in EstadoComida.values)
                  ChoiceChip(
                    label: Text(e.etiqueta),
                    selected: reg?.estado == e,
                    showCheckmark: false,
                    selectedColor: colores.primary,
                    labelStyle: TextStyle(
                      color: reg?.estado == e ? colores.onPrimary : null,
                    ),
                    onSelected: (_) => _marcar(c, e),
                  ),
              ],
            ),
            if (reg != null &&
                (reg.estado == EstadoComida.cambie ||
                    reg.estado == EstadoComida.parcial))
              InkWell(
                onTap: () => _editarNota(c, reg),
                child: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                    children: [
                      Icon(Icons.edit_note, size: 18, color: colores.primary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          textoNota(reg),
                          style: tema.textTheme.bodySmall?.copyWith(
                            color: colores.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _tarjetaSemana() {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final hoy = _soloFecha(DateTime.now());
    final lunes = DateTime(hoy.year, hoy.month, hoy.day - (hoy.weekday - 1));
    final dias = [
      for (int i = 0; i < 7; i++) DateTime(lunes.year, lunes.month, lunes.day + i),
    ];
    final pct = cumplimientoSemana(_comidas, _config, _registros, hoy);
    final racha = rachaNutricion(_comidas, _config, _registros, hoy);
    const letras = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.bar_chart, color: colores.primary),
                const SizedBox(width: 8),
                Text('Cumplimiento semanal', style: tema.textTheme.titleMedium),
                const Spacer(),
                Text(
                  pct == null ? '-' : '${(pct * 100).round()}%',
                  style: tema.textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: pct ?? 0,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
              backgroundColor: colores.outlineVariant,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final d in dias)
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => _irA(d),
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Column(
                        children: [
                          Text(letras[d.weekday - 1],
                              style: tema.textTheme.bodySmall),
                          const SizedBox(height: 6),
                          _circuloDia(d, hoy, colores),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Racha: $racha ${racha == 1 ? 'día' : 'días'} (los días libres no la rompen)',
              style: tema.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _circuloDia(DateTime d, DateTime hoy, ColorScheme colores) {
    final libre = _config.diasLibres.contains(d.weekday);
    final futuro = d.isAfter(hoy);
    final cumplido = !futuro &&
        diaNutricionCumplido(
          cumplimientoDia(_comidas, _config, _registros, d),
        );
    final seleccionado = d == _fecha;

    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: cumplido ? colores.primary : null,
        border: Border.all(
          color: seleccionado ? colores.primary : colores.outlineVariant,
          width: seleccionado ? 2 : 1,
        ),
      ),
      child: cumplido
          ? Icon(Icons.check, size: 18, color: colores.onPrimary)
          : libre
              ? Icon(Icons.remove, size: 16, color: colores.outline)
              : null,
    );
  }
}

class _DialogoTexto extends StatefulWidget {
  final String titulo;
  final String etiqueta;
  final String inicial;
  final int lineas;

  const _DialogoTexto({
    required this.titulo,
    required this.etiqueta,
    required this.inicial,
    required this.lineas,
  });

  @override
  State<_DialogoTexto> createState() => _DialogoTextoState();
}

class _DialogoTextoState extends State<_DialogoTexto> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.inicial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.titulo),
      content: TextField(
        controller: _controller,
        autofocus: true,
        minLines: 1,
        maxLines: widget.lineas,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: widget.etiqueta),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}