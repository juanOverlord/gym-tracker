import 'package:flutter/material.dart';
import '../models/sesion.dart';
import '../services/almacen.dart';
import '../utils/formato.dart';
import '../utils/racha.dart';
import '../widgets/musculos_semana.dart';
import 'detalle_sesion_screen.dart';
import 'progreso_lista_screen.dart';

class HistorialScreen extends StatefulWidget {
  const HistorialScreen({super.key});

  @override
  State<HistorialScreen> createState() => _HistorialScreenState();
}

class _HistorialScreenState extends State<HistorialScreen> {
  final _almacen = Almacen();
  List<Sesion> _sesiones = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    Almacen.cambiosSesiones.addListener(_cargar);
    _cargar();
  }

  @override
  void dispose() {
    Almacen.cambiosSesiones.removeListener(_cargar);
    super.dispose();
  }

  Future<void> _cargar() async {
    final lista = await _almacen.cargarSesiones();
    lista.sort((a, b) => b.inicio.compareTo(a.inicio));
    if (!mounted) return;
    setState(() {
      _sesiones = lista;
      _cargando = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_sesiones.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Aún no hay entrenamientos.\nCuando termines uno, aparecerá aquí.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final items = <Widget>[
      _ResumenHistorial(sesiones: _sesiones, hoy: DateTime.now()),
      MusculosSemana(sesiones: _sesiones),
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ListaProgresoScreen()),
          ),
          icon: const Icon(Icons.show_chart),
          label: const Text('Progreso por ejercicio'),
        ),
      ),
    ];

    int? mes;
    int? anio;
    for (final s in _sesiones) {
      if (s.inicio.month != mes || s.inicio.year != anio) {
        mes = s.inicio.month;
        anio = s.inicio.year;
        items.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
            child: Text(
              mayuscula('${nombreMes(s.inicio.month)} ${s.inicio.year}'),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                  ),
            ),
          ),
        );
      }
      items.add(_TarjetaSesion(sesion: s));
    }

    return ListView(
      padding: const EdgeInsets.all(12),
      children: items,
    );
  }
}

const _letras = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

class _ResumenHistorial extends StatelessWidget {
  final List<Sesion> sesiones;
  final DateTime hoy;

  const _ResumenHistorial({required this.sesiones, required this.hoy});

  @override
  Widget build(BuildContext context) {
    final semana = inicioSemana(hoy);
    final enSemana =
        sesiones.where((s) => inicioSemana(s.inicio) == semana).length;
    final racha = rachaSemanas(sesiones, hoy);
    final dias = diasEntrenadosSemana(sesiones, hoy);
    final colores = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _Estadistica(
                    titulo: 'Entrenamientos',
                    valor: '${sesiones.length}',
                  ),
                ),
                Expanded(
                  child: _Estadistica(
                    titulo: 'Esta semana',
                    valor: '$enSemana',
                  ),
                ),
                Expanded(
                  child: _Estadistica(
                    titulo: 'Racha',
                    valor: racha == 1 ? '1 sem' : '$racha sem',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                for (int d = 1; d <= 7; d++)
                  Column(
                    children: [
                      Text(
                        _letras[d - 1],
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: dias.contains(d) ? colores.primary : null,
                          border: Border.all(
                            color: d == hoy.weekday
                                ? colores.primary
                                : colores.outlineVariant,
                            width: d == hoy.weekday ? 2 : 1,
                          ),
                        ),
                        child: dias.contains(d)
                            ? Icon(Icons.check,
                                size: 18, color: colores.onPrimary)
                            : null,
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Estadistica extends StatelessWidget {
  final String titulo;
  final String valor;

  const _Estadistica({required this.titulo, required this.valor});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(valor, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 2),
        Text(titulo, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _TarjetaSesion extends StatelessWidget {
  final Sesion sesion;

  const _TarjetaSesion({required this.sesion});

  @override
  Widget build(BuildContext context) {
    final series =
        sesion.ejercicios.fold<int>(0, (a, e) => a + e.series.length);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => DetalleSesionScreen(sesion: sesion),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      sesion.rutinaNombre,
                      style: Theme.of(context).textTheme.titleMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '${mayuscula(fechaLarga(sesion.inicio))} · ${horaCorta(sesion.inicio)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _DatoSesion(
                    icono: Icons.timer_outlined,
                    texto: formatoTiempo(
                        Duration(seconds: sesion.duracionSegundos)),
                  ),
                  const SizedBox(width: 16),
                  _DatoSesion(
                    icono: Icons.fitness_center,
                    texto: '${sesion.ejercicios.length} ejerc.',
                  ),
                  const SizedBox(width: 16),
                  _DatoSesion(
                    icono: Icons.format_list_numbered,
                    texto: '$series series',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DatoSesion extends StatelessWidget {
  final IconData icono;
  final String texto;

  const _DatoSesion({required this.icono, required this.texto});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 16, color: Theme.of(context).colorScheme.secondary),
        const SizedBox(width: 4),
        Text(texto, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
} 