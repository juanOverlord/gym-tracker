import 'dart:math';
import 'package:flutter/material.dart';
import '../models/ajustes.dart';
import '../models/habito.dart';
import '../services/almacen.dart';
import '../services/habitos_almacen.dart';
import '../services/notificaciones.dart';
import '../utils/formato.dart';
import '../utils/habitos.dart';
import '../utils/unidades.dart';
import '../widgets/grafica_lineas.dart';

DateTime _soloFecha(DateTime f) => DateTime(f.year, f.month, f.day);

class HabitosScreen extends StatefulWidget {
  const HabitosScreen({super.key});

  @override
  State<HabitosScreen> createState() => _HabitosScreenState();
}

class _HabitosScreenState extends State<HabitosScreen> {
  final _almacen = AlmacenHabitos();
  final _almacenGeneral = Almacen();

  DateTime _fecha = _soloFecha(DateTime.now());
  List<Habito> _habitos = [];
  Map<String, RegistroDia> _registros = {};
  Ajustes _ajustes = const Ajustes();
  bool _cargando = true;

  bool get _esHoy => _fecha == _soloFecha(DateTime.now());
  String get _clave => claveFecha(_fecha);
  RegistroDia get _registro => _registros[_clave] ?? RegistroDia();

  @override
  void initState() {
    super.initState();
    AlmacenHabitos.cambios.addListener(_cargar);
    _cargar();
  }

  @override
  void dispose() {
    AlmacenHabitos.cambios.removeListener(_cargar);
    super.dispose();
  }

  Future<void> _cargar() async {
    final habitos = await _almacen.cargarHabitos();
    final registros = await _almacen.cargarRegistros();
    final ajustes = await _almacenGeneral.cargarAjustes();
    if (!mounted) return;
    setState(() {
      _habitos = habitos;
      _registros = registros;
      _ajustes = ajustes;
      _cargando = false;
    });
  }

  void _irA(DateTime f) => setState(() => _fecha = _soloFecha(f));

  /// Aplica un cambio al registro del día que se está viendo y lo guarda.
  Future<void> _editar(void Function(RegistroDia r) cambio) async {
    final r = _registros[_clave] ?? RegistroDia();
    cambio(r);
    setState(() => _registros[_clave] = r);
    await _almacen.guardarRegistro(_clave, r);
    // Si ya cumpliste la meta de agua, se cancelan los recordatorios de hoy
    Notificaciones.instancia.reprogramarRecordatoriosAgua();
  }

  // ---------------------------------------------------------------- agua

  void _sumarAgua(int ml) =>
      _editar((x) => x.aguaMl = min(10000, max(0, x.aguaMl + ml)));

  Future<void> _otraCantidad() async {
    final ml = await showDialog<int>(
      context: context,
      builder: (_) => const _DialogoCantidad(),
    );
    if (ml != null && ml > 0) _sumarAgua(ml);
  }

  // --------------------------------------------------------------- sueño

  Future<void> _editarSueno() async {
    final r = _registro;
    final datos = await showModalBottomSheet<_DatosSueno>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _HojaSueno(
        dormir: r.dormirMin ?? 1380,
        despertar: r.despertarMin ?? 420,
        calidad: r.calidadSueno,
      ),
    );
    if (datos == null) return;
    _editar((x) {
      x.dormirMin = datos.dormir;
      x.despertarMin = datos.despertar;
      x.calidadSueno = datos.calidad;
    });
  }

  // -------------------------------------------------------------- hábitos

  Future<void> _agregarHabito() async {
    final nuevo = await showDialog<Habito>(
      context: context,
      builder: (_) => const _DialogoHabito(),
    );
    if (nuevo == null) return;
    final lista = [..._habitos, nuevo];
    setState(() => _habitos = lista);
    await _almacen.guardarHabitos(lista);
  }

  Future<void> _editarHabito(Habito h) async {
    final editado = await showDialog<Habito>(
      context: context,
      builder: (_) => _DialogoHabito(habito: h),
    );
    if (editado == null) return;
    final lista = _habitos.map((x) => x.id == h.id ? editado : x).toList();
    setState(() => _habitos = lista);
    await _almacen.guardarHabitos(lista);
  }

  Future<void> _eliminarHabito(Habito h) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Eliminar hábito?'),
        content: Text('Se quitará "${h.nombre}" de tu lista.'),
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
    final lista = _habitos.where((x) => x.id != h.id).toList();
    setState(() => _habitos = lista);
    await _almacen.guardarHabitos(lista);
  }

  // ---------------------------------------------------------------- peso

  Future<void> _registrarPeso() async {
    final r = _registro;
    final res = await showDialog<_ResultadoPeso>(
      context: context,
      builder: (_) => _DialogoPeso(
        inicial: r.pesoKg == null ? '' : Unidades.numero(r.pesoKg!),
        puedeBorrar: r.pesoKg != null,
      ),
    );
    if (res == null) return;
    _editar((x) => x.pesoKg = res.borrar ? null : Unidades.aKg(res.valor!));
  }

  // ------------------------------------------------------------- pantalla

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Center(child: CircularProgressIndicator());
    }
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _encabezadoFecha(),
        _tarjetaAgua(),
        _tarjetaSueno(),
        _tarjetaHabitos(),
        _tarjetaPeso(),
        _tarjetaSemana(),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _encabezadoFecha() {
    final tema = Theme.of(context);
    final hoy = _soloFecha(DateTime.now());
    final ayer = DateTime(hoy.year, hoy.month, hoy.day - 1);
    final titulo = _fecha == hoy
        ? 'Hoy'
        : _fecha == ayer
            ? 'Ayer'
            : mayuscula(fechaLarga(_fecha));
    final p = progresoDia(_registros[_clave], _habitos, _ajustes, _fecha);

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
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
                Text(
                  '${p.hechos} de ${p.total} hábitos cumplidos',
                  style: tema.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Día siguiente',
            icon: const Icon(Icons.chevron_right),
            onPressed: _esHoy
                ? null
                : () =>
                    _irA(DateTime(_fecha.year, _fecha.month, _fecha.day + 1)),
          ),
        ],
      ),
    );
  }

  Widget _tarjetaAgua() {
    final tema = Theme.of(context);
    final r = _registro;
    final meta = _ajustes.metaAguaMl;
    final progreso = meta == 0 ? 0.0 : min(1.0, r.aguaMl / meta);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.water_drop_outlined,
                    color: tema.colorScheme.primary),
                const SizedBox(width: 8),
                Text('Agua', style: tema.textTheme.titleMedium),
                const Spacer(),
                Text(
                  '${litrosTexto(r.aguaMl)} / ${litrosTexto(meta)} L',
                  style: tema.textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: progreso,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
              backgroundColor: tema.colorScheme.outlineVariant,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                OutlinedButton(
                  onPressed: r.aguaMl > 0 ? () => _sumarAgua(-250) : null,
                  child: const Text('-250'),
                ),
                OutlinedButton(
                  onPressed: () => _sumarAgua(250),
                  child: const Text('+250 ml'),
                ),
                OutlinedButton(
                  onPressed: () => _sumarAgua(500),
                  child: const Text('+500 ml'),
                ),
                TextButton(
                  onPressed: _otraCantidad,
                  child: const Text('Otro'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _tarjetaSueno() {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final r = _registro;
    final tieneDatos = r.dormirMin != null && r.despertarMin != null;
    final meta = _ajustes.metaSuenoMin;
    final progreso = meta == 0 ? 0.0 : min(1.0, r.suenoMin / meta);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _editarSueno,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.bedtime_outlined, color: colores.primary),
                  const SizedBox(width: 8),
                  Text('Sueño', style: tema.textTheme.titleMedium),
                  const Spacer(),
                  Text(
                    tieneDatos
                        ? '${horasMinTexto(r.suenoMin)} / ${horasMinTexto(meta)}'
                        : 'Meta ${horasMinTexto(meta)}',
                    style: tema.textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: progreso,
                minHeight: 8,
                borderRadius: BorderRadius.circular(4),
                backgroundColor: colores.outlineVariant,
              ),
              const SizedBox(height: 10),
              if (tieneDatos)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${horaTexto(r.dormirMin!)} a ${horaTexto(r.despertarMin!)}',
                      style: tema.textTheme.bodySmall,
                    ),
                    if (r.calidadSueno > 0)
                      Row(
                        children: [
                          Text('Calidad ', style: tema.textTheme.bodySmall),
                          for (int i = 1; i <= 5; i++)
                            Padding(
                              padding: const EdgeInsets.only(left: 3),
                              child: Icon(
                                i <= r.calidadSueno
                                    ? Icons.circle
                                    : Icons.circle_outlined,
                                size: 10,
                                color: colores.primary,
                              ),
                            ),
                        ],
                      ),
                  ],
                )
              else
                Text(
                  'Toca para registrar cómo dormiste',
                  style: tema.textTheme.bodySmall,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tarjetaHabitos() {
    final tema = Theme.of(context);
    final r = _registro;
    final delDia = _habitos.where((h) => h.aplicaEn(_fecha)).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 6, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.checklist, color: tema.colorScheme.primary),
                const SizedBox(width: 8),
                Text('Mis hábitos', style: tema.textTheme.titleMedium),
                const Spacer(),
                IconButton(
                  tooltip: 'Agregar hábito',
                  icon: const Icon(Icons.add),
                  onPressed: _agregarHabito,
                ),
              ],
            ),
            if (_habitos.isEmpty)
              Padding(
                padding: const EdgeInsets.only(right: 8, bottom: 4),
                child: Text(
                  'Crea tus propios hábitos, como tomar creatina o estirar 10 minutos.',
                  style: tema.textTheme.bodySmall,
                ),
              )
            else if (delDia.isEmpty)
              Padding(
                padding: const EdgeInsets.only(right: 8, bottom: 4),
                child: Text(
                  'Ninguno de tus hábitos toca este día.',
                  style: tema.textTheme.bodySmall,
                ),
              )
            else
              for (final h in delDia) _filaHabito(h, r),
          ],
        ),
      ),
    );
  }

  Widget _filaHabito(Habito h, RegistroDia r) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final valor = r.habitos[h.id] ?? 0;
    final cumplido = valor >= h.meta;

    final marca = Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: cumplido ? colores.primary : null,
        border:
            cumplido ? null : Border.all(color: colores.outline, width: 1.5),
      ),
      child: cumplido
          ? Icon(Icons.check, size: 16, color: colores.onPrimary)
          : null,
    );

    final menu = PopupMenuButton<String>(
      tooltip: 'Más opciones',
      onSelected: (v) {
        if (v == 'editar') _editarHabito(h);
        if (v == 'eliminar') _eliminarHabito(h);
      },
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'editar', child: Text('Editar')),
        PopupMenuItem(value: 'eliminar', child: Text('Eliminar')),
      ],
    );

    if (!h.contador) {
      return InkWell(
        onTap: () => _editar((x) => x.habitos[h.id] = cumplido ? 0 : 1),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              marca,
              const SizedBox(width: 12),
              Expanded(child: Text(h.nombre)),
              menu,
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          marca,
          const SizedBox(width: 12),
          Expanded(child: Text(h.nombre)),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.remove_circle_outline),
            onPressed:
                valor > 0 ? () => _editar((x) => x.habitos[h.id] = valor - 1) : null,
          ),
          Text(
            '$valor/${h.meta}${h.unidad.isEmpty ? '' : ' ${h.unidad}'}',
            style: tema.textTheme.bodySmall,
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () => _editar((x) => x.habitos[h.id] = valor + 1),
          ),
          menu,
        ],
      ),
    );
  }

  Widget _tarjetaPeso() {
    return ValueListenableBuilder<bool>(
      valueListenable: Unidades.usaLibras,
      builder: (context, _, _) {
        final tema = Theme.of(context);
        final r = _registro;

        final conPeso = _registros.entries
            .where((e) => e.value.pesoKg != null)
            .toList()
          ..sort((a, b) => a.key.compareTo(b.key));
        final recientes =
            conPeso.length > 30 ? conPeso.sublist(conPeso.length - 30) : conPeso;
        final valores = [
          for (final e in recientes) Unidades.aMostrar(e.value.pesoKg!),
        ];
        final fechas = [for (final e in recientes) DateTime.parse(e.key)];

        String cambio = '';
        if (valores.length > 1) {
          final delta = valores.last - valores.first;
          final texto = formatoNumero((delta * 10).round() / 10);
          cambio =
              '${delta > 0 ? '+' : ''}$texto ${Unidades.etiqueta} desde el ${diaMes(fechas.first)}';
        }

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.monitor_weight_outlined,
                        color: tema.colorScheme.primary),
                    const SizedBox(width: 8),
                    Text('Peso corporal', style: tema.textTheme.titleMedium),
                    const Spacer(),
                    Text(
                      conPeso.isEmpty
                          ? '-'
                          : Unidades.texto(conPeso.last.value.pesoKg!),
                      style: tema.textTheme.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (recientes.isEmpty)
                  Text(
                    'Registra tu peso para ver cómo evoluciona.',
                    style: tema.textTheme.bodySmall,
                  )
                else ...[
                  GraficaLineas(
                    valores: valores,
                    fechas: fechas,
                    formato: (v) => formatoNumero((v * 10).round() / 10),
                  ),
                  if (cambio.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(cambio, style: tema.textTheme.bodySmall),
                    ),
                ],
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _registrarPeso,
                  icon: const Icon(Icons.add),
                  label: Text(
                    r.pesoKg == null
                        ? 'Registrar peso de este día'
                        : 'Editar peso: ${Unidades.texto(r.pesoKg!)}',
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _tarjetaSemana() {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final hoy = _soloFecha(DateTime.now());
    final dias = [
      for (int i = 6; i >= 0; i--) DateTime(hoy.year, hoy.month, hoy.day - i),
    ];
    final racha = rachaHabitos(_registros, _habitos, _ajustes, hoy);
    const letras = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.local_fire_department, color: colores.primary),
                const SizedBox(width: 8),
                Text('Últimos 7 días', style: tema.textTheme.titleMedium),
                const Spacer(),
                Text(
                  'Racha: $racha ${racha == 1 ? 'día' : 'días'}',
                  style: tema.textTheme.bodySmall,
                ),
              ],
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
                          Text(
                            letras[d.weekday - 1],
                            style: tema.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 6),
                          _circuloDia(d, colores),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Toca un día para verlo o corregirlo.',
              style: tema.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _circuloDia(DateTime d, ColorScheme colores) {
    final cumplido = diaCumplido(
      registro: _registros[claveFecha(d)],
      habitos: _habitos,
      ajustes: _ajustes,
      fecha: d,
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
          : null,
    );
  }
}

// ======================================================================
// Diálogos y hojas
// ======================================================================

class _DialogoCantidad extends StatefulWidget {
  const _DialogoCantidad();

  @override
  State<_DialogoCantidad> createState() => _DialogoCantidadState();
}

class _DialogoCantidadState extends State<_DialogoCantidad> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Cantidad de agua'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(
          labelText: 'Mililitros',
          suffixText: 'ml',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(context).pop(int.tryParse(_controller.text) ?? 0),
          child: const Text('Agregar'),
        ),
      ],
    );
  }
}

class _DatosSueno {
  final int? dormir;
  final int? despertar;
  final int calidad;

  const _DatosSueno({
    required this.dormir,
    required this.despertar,
    required this.calidad,
  });
}

class _HojaSueno extends StatefulWidget {
  final int dormir;
  final int despertar;
  final int calidad;

  const _HojaSueno({
    required this.dormir,
    required this.despertar,
    required this.calidad,
  });

  @override
  State<_HojaSueno> createState() => _HojaSuenoState();
}

class _HojaSuenoState extends State<_HojaSueno> {
  late int _dormir = widget.dormir;
  late int _despertar = widget.despertar;
  late int _calidad = widget.calidad;

  Future<void> _elegir(bool dormir) async {
    final actual = dormir ? _dormir : _despertar;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: actual ~/ 60, minute: actual % 60),
    );
    if (t == null) return;
    setState(() {
      final minutos = t.hour * 60 + t.minute;
      if (dormir) {
        _dormir = minutos;
      } else {
        _despertar = minutos;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final duracion =
        RegistroDia(dormirMin: _dormir, despertarMin: _despertar).suenoMin;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Registrar sueño', style: tema.textTheme.titleMedium),
            const SizedBox(height: 4),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.bedtime_outlined),
              title: const Text('Me dormí'),
              trailing:
                  Text(horaTexto(_dormir), style: tema.textTheme.titleMedium),
              onTap: () => _elegir(true),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.wb_sunny_outlined),
              title: const Text('Desperté'),
              trailing: Text(horaTexto(_despertar),
                  style: tema.textTheme.titleMedium),
              onTap: () => _elegir(false),
            ),
            Text(
              'Dormiste ${horasMinTexto(duracion)}',
              style: tema.textTheme.bodyMedium?.copyWith(
                color: tema.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text('Calidad', style: tema.textTheme.bodySmall),
            Row(
              children: [
                for (int i = 1; i <= 5; i++)
                  IconButton(
                    icon: Icon(
                      i <= _calidad ? Icons.star : Icons.star_border,
                      color: tema.colorScheme.primary,
                    ),
                    onPressed: () =>
                        setState(() => _calidad = _calidad == i ? 0 : i),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(
                    const _DatosSueno(
                        dormir: null, despertar: null, calidad: 0),
                  ),
                  child: const Text('Quitar registro'),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(
                    _DatosSueno(
                      dormir: _dormir,
                      despertar: _despertar,
                      calidad: _calidad,
                    ),
                  ),
                  child: const Text('Guardar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogoHabito extends StatefulWidget {
  final Habito? habito;

  const _DialogoHabito({this.habito});

  @override
  State<_DialogoHabito> createState() => _DialogoHabitoState();
}

class _DialogoHabitoState extends State<_DialogoHabito> {
  late final TextEditingController _nombre =
      TextEditingController(text: widget.habito?.nombre ?? '');
  late final TextEditingController _meta =
      TextEditingController(text: '${widget.habito?.meta ?? 3}');
  late final TextEditingController _unidad =
      TextEditingController(text: widget.habito?.unidad ?? '');
  late bool _contador = widget.habito?.contador ?? false;
  late final Set<int> _dias = {
    ...(widget.habito?.dias ?? const [1, 2, 3, 4, 5, 6, 7]),
  };

  static const _letras = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  @override
  void dispose() {
    _nombre.dispose();
    _meta.dispose();
    _unidad.dispose();
    super.dispose();
  }

  void _guardar() {
    final nombre = _nombre.text.trim();
    if (nombre.isEmpty || _dias.isEmpty) return;
    final meta = max(1, int.tryParse(_meta.text) ?? 1);
    final dias = _dias.toList()..sort();
    Navigator.of(context).pop(
      Habito(
        id: widget.habito?.id ?? 'h_${DateTime.now().millisecondsSinceEpoch}',
        nombre: nombre,
        creado: widget.habito?.creado ?? claveFecha(DateTime.now()),
        contador: _contador,
        meta: _contador ? meta : 1,
        unidad: _contador ? _unidad.text.trim() : '',
        dias: dias,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.habito == null ? 'Nuevo hábito' : 'Editar hábito'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nombre,
              autofocus: widget.habito == null,
              decoration: const InputDecoration(
                labelText: 'Nombre',
                hintText: 'Creatina, estirar 10 min...',
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: false, label: Text('Sí o no')),
                  ButtonSegment(value: true, label: Text('Contador')),
                ],
                selected: {_contador},
                onSelectionChanged: (s) => setState(() => _contador = s.first),
              ),
            ),
            if (_contador) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _meta,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Meta diaria'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _unidad,
                      decoration: const InputDecoration(
                        labelText: 'Unidad',
                        hintText: 'comidas',
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Text('Días', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                for (int i = 0; i < 7; i++)
                  FilterChip(
                    label: Text(_letras[i]),
                    selected: _dias.contains(i + 1),
                    onSelected: (sel) => setState(() {
                      if (sel) {
                        _dias.add(i + 1);
                      } else {
                        _dias.remove(i + 1);
                      }
                    }),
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

class _ResultadoPeso {
  final double? valor;
  final bool borrar;

  const _ResultadoPeso({this.valor, this.borrar = false});
}

class _DialogoPeso extends StatefulWidget {
  final String inicial;
  final bool puedeBorrar;

  const _DialogoPeso({required this.inicial, required this.puedeBorrar});

  @override
  State<_DialogoPeso> createState() => _DialogoPesoState();
}

class _DialogoPesoState extends State<_DialogoPeso> {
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
      title: const Text('Peso corporal'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: 'Peso',
          suffixText: Unidades.etiqueta,
        ),
      ),
      actions: [
        if (widget.puedeBorrar)
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop(const _ResultadoPeso(borrar: true)),
            child: const Text('Borrar'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            final v = double.tryParse(_controller.text.replaceAll(',', '.'));
            if (v == null || v <= 0) return;
            Navigator.of(context).pop(_ResultadoPeso(valor: v));
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}