import 'package:flutter/material.dart';
import '../models/rutina.dart';
import '../services/almacen.dart';

class SelectorEjercicio extends StatefulWidget {
  const SelectorEjercicio({super.key});

  @override
  State<SelectorEjercicio> createState() => _SelectorEjercicioState();
}

class _SelectorEjercicioState extends State<SelectorEjercicio> {
  final _almacen = Almacen();
  List<Ejercicio> _todos = [];
  final List<Ejercicio> _seleccion = [];
  String _busqueda = '';
  String? _grupoFiltro; // null = todos

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final propios = await _almacen.cargarEjerciciosPropios();
    if (!mounted) return;
    setState(() => _todos = [...Almacen.catalogoBase, ...propios]);
  }

  bool _estaSeleccionado(Ejercicio e) => _seleccion.any((x) => x.id == e.id);

  void _alternar(Ejercicio e) {
    setState(() {
      if (_estaSeleccionado(e)) {
        _seleccion.removeWhere((x) => x.id == e.id);
      } else {
        _seleccion.add(e);
      }
    });
  }

  Future<void> _crearNuevo() async {
    final nuevo = await showDialog<Ejercicio>(
      context: context,
      builder: (_) => const _DialogoNuevoEjercicio(),
    );
    if (nuevo == null) return;
    final propios = await _almacen.cargarEjerciciosPropios();
    propios.add(nuevo);
    await _almacen.guardarEjerciciosPropios(propios);
    if (!mounted) return;
    setState(() {
      _todos = [..._todos, nuevo];
      _seleccion.add(nuevo);
    });
  }

  bool _coincide(Ejercicio e) {
    final filtro = _grupoFiltro;
    if (filtro != null &&
        e.grupo != filtro &&
        !e.secundarios.contains(filtro)) {
      return false;
    }
    final q = _busqueda.trim().toLowerCase();
    if (q.isEmpty) return true;
    return e.nombre.toLowerCase().contains(q) ||
        e.grupo.toLowerCase().contains(q) ||
        e.equipo.toLowerCase().contains(q) ||
        e.secundarios.any((s) => s.toLowerCase().contains(q));
  }

    String _subtitulo(Ejercicio e, {bool mostrarPrincipal = false}) {
    final partes = <String>[];
    if (mostrarPrincipal) partes.add('Principal: ${e.grupo}');
    if (e.equipo.isNotEmpty) partes.add(e.equipo);
    if (e.unilateral) partes.add('Unilateral');
    if (e.secundarios.isNotEmpty) {
      partes.add('Secundario: ${e.secundarios.join(', ')}');
    }
    return partes.join(' · ');
  }

  Widget _encabezado(String texto) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        texto,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }

  Widget _fila(Ejercicio e, {bool mostrarPrincipal = false}) {
    final sub = _subtitulo(e, mostrarPrincipal: mostrarPrincipal);
    return CheckboxListTile(
      controlAffinity: ListTileControlAffinity.trailing,
      value: _estaSeleccionado(e),
      onChanged: (_) => _alternar(e),
      title: Text(e.nombre),
      subtitle: sub.isEmpty ? null : Text(sub),
    );
  }

  List<Widget> _lista() {
    final filtrados = _todos.where(_coincide).toList();
    final widgets = <Widget>[];

    void seccion(String titulo, List<Ejercicio> lista,
        {bool mostrarPrincipal = false}) {
      if (lista.isEmpty) return;
      widgets.add(_encabezado(titulo));
      for (final e in lista) {
        widgets.add(_fila(e, mostrarPrincipal: mostrarPrincipal));
      }
    }

    final filtro = _grupoFiltro;
    if (filtro == null) {
      for (final g in Almacen.grupos) {
        seccion(g, filtrados.where((e) => e.grupo == g).toList());
      }
    } else {
      seccion(filtro, filtrados.where((e) => e.grupo == filtro).toList());
      seccion(
        'También trabajan $filtro',
        filtrados
            .where((e) => e.grupo != filtro && e.secundarios.contains(filtro))
            .toList(),
        mostrarPrincipal: true,
      );
    }

    if (widgets.isEmpty) {
      widgets.add(const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: Text('No se encontraron ejercicios')),
      ));
    }
    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    final n = _seleccion.length;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.8,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Buscar ejercicio, músculo o equipo',
                  border: OutlineInputBorder(),
                ),
                onChanged: (v) => setState(() => _busqueda = v),
              ),
            ),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('Todos'),
                      selected: _grupoFiltro == null,
                      onSelected: (_) => setState(() => _grupoFiltro = null),
                    ),
                  ),
                  for (final g in Almacen.grupos)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(g),
                        selected: _grupoFiltro == g,
                        onSelected: (_) => setState(() => _grupoFiltro = g),
                      ),
                    ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.add_circle_outline),
              title: const Text('Crear ejercicio nuevo'),
              onTap: _crearNuevo,
            ),
            const Divider(height: 1),
            Expanded(child: ListView(children: _lista())),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: n == 0
                        ? null
                        : () => Navigator.of(context)
                            .pop(List<Ejercicio>.from(_seleccion)),
                    child: Text(
                      n == 0
                          ? 'Selecciona ejercicios'
                          : 'Agregar $n ejercicio${n == 1 ? '' : 's'}',
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogoNuevoEjercicio extends StatefulWidget {
  const _DialogoNuevoEjercicio();

  @override
  State<_DialogoNuevoEjercicio> createState() => _DialogoNuevoEjercicioState();
}

class _DialogoNuevoEjercicioState extends State<_DialogoNuevoEjercicio> {
  final _nombre = TextEditingController();
  final _equipo = TextEditingController();
  String _grupo = Almacen.grupos.first;
  bool _unilateral = false;
  final Set<String> _secundarios = {};

  @override
  void dispose() {
    _nombre.dispose();
    _equipo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final conCronometro = gruposCronometro.contains(_grupo);
    final posiblesSecundarios = Almacen.grupos
        .where((g) => g != _grupo && !gruposCronometro.contains(g))
        .toList();

    return AlertDialog(
      title: const Text('Nuevo ejercicio'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nombre,
              decoration: const InputDecoration(labelText: 'Nombre'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _equipo,
              decoration: const InputDecoration(
                labelText: 'Equipo (opcional)',
                hintText: 'Barra, mancuernas, polea...',
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _grupo,
              decoration: const InputDecoration(labelText: 'Músculo o tipo'),
              items: Almacen.grupos
                  .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                  .toList(),
              onChanged: (v) => setState(() {
                _grupo = v ?? _grupo;
                _secundarios.remove(_grupo);
                if (gruposCronometro.contains(_grupo)) {
                  _secundarios.clear();
                  _unilateral = false;
                }
              }),
            ),
            if (conCronometro)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Este tipo se mide con cronómetro, sin peso ni repeticiones.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              )
            else ...[
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Unilateral (izquierda y derecha)'),
                subtitle: const Text(
                  'Registra la misma cantidad de series para cada lado',
                ),
                value: _unilateral,
                onChanged: (v) => setState(() => _unilateral = v ?? false),
              ),
              const SizedBox(height: 8),
              Text(
                'Músculos secundarios (opcional)',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final g in posiblesSecundarios)
                    FilterChip(
                      label: Text(g),
                      selected: _secundarios.contains(g),
                      onSelected: (sel) => setState(() {
                        if (sel) {
                          _secundarios.add(g);
                        } else {
                          _secundarios.remove(g);
                        }
                      }),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            final nombre = _nombre.text.trim();
            if (nombre.isEmpty) return;
            Navigator.of(context).pop(
              Ejercicio(
                id: 'propio_${DateTime.now().millisecondsSinceEpoch}',
                nombre: nombre,
                grupo: _grupo,
                equipo: _equipo.text.trim(),
                unilateral: _unilateral && !conCronometro,
                secundarios: _secundarios.toList(),
              ),
            );
          },
          child: const Text('Crear'),
        ),
      ],
    );
  }
}