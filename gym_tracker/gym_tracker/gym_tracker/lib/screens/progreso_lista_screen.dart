import 'package:flutter/material.dart';
import '../services/almacen.dart';
import '../utils/formato.dart';
import '../utils/progreso.dart';
import '../utils/unidades.dart';
import 'progreso_ejercicio_screen.dart';

class ListaProgresoScreen extends StatefulWidget {
  const ListaProgresoScreen({super.key});

  @override
  State<ListaProgresoScreen> createState() => _ListaProgresoScreenState();
}

class _ListaProgresoScreenState extends State<ListaProgresoScreen> {
  final _almacen = Almacen();
  List<ResumenEjercicio> _todos = [];
  String _busqueda = '';
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final sesiones = await _almacen.cargarSesiones();
    if (!mounted) return;
    setState(() {
      _todos = resumenesEjercicios(sesiones);
      _cargando = false;
    });
  }

  String _mejorMarca(ResumenEjercicio r) {
    if (r.ejercicio.usaCronometro) {
      return r.mejorSegundos > 0
          ? formatoTiempo(Duration(seconds: r.mejorSegundos))
          : '-';
    }
    if (r.mejorPeso > 0) return Unidades.texto(r.mejorPeso);
    return r.mejorReps > 0 ? '${r.mejorReps} reps' : '-';
  }

  @override
  Widget build(BuildContext context) {
    final q = _busqueda.trim().toLowerCase();
    final filtrados = _todos
        .where((r) =>
            q.isEmpty ||
            r.ejercicio.nombre.toLowerCase().contains(q) ||
            r.ejercicio.grupo.toLowerCase().contains(q))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Progreso por ejercicio')),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _todos.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Aún no hay datos.\nCuando termines un entrenamiento, aquí verás tu progreso.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: TextField(
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search),
                          hintText: 'Buscar ejercicio o músculo',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (v) => setState(() => _busqueda = v),
                      ),
                    ),
                    Expanded(
                      child: filtrados.isEmpty
                          ? const Center(
                              child: Text('No se encontraron ejercicios'),
                            )
                          : ListView.builder(
                              itemCount: filtrados.length,
                              itemBuilder: (context, i) {
                                final r = filtrados[i];
                                return ListTile(
                                  title: Text(r.ejercicio.nombre),
                                  subtitle: Text(
                                    '${r.ejercicio.grupo} · ${r.entrenamientos} '
                                    '${r.entrenamientos == 1 ? 'entrenamiento' : 'entrenamientos'}',
                                  ),
                                  trailing: Text(
                                    _mejorMarca(r),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary,
                                        ),
                                  ),
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => ProgresoEjercicioScreen(
                                        ejercicio: r.ejercicio,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
    );
  }
}