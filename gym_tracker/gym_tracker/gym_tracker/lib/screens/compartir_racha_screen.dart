import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/sesion.dart';
import '../theme/app_theme.dart';
import '../utils/formato.dart';

class CompartirRachaScreen extends StatefulWidget {
  final Sesion sesion;
  final int total;
  final int racha;
  final Set<int> dias;

  const CompartirRachaScreen({
    super.key,
    required this.sesion,
    required this.total,
    required this.racha,
    required this.dias,
  });

  @override
  State<CompartirRachaScreen> createState() => _CompartirRachaScreenState();
}

class _CompartirRachaScreenState extends State<CompartirRachaScreen> {
  final GlobalKey _clave = GlobalKey();
  bool _compartiendo = false;

  Future<void> _compartir() async {
    if (_compartiendo) return;
    setState(() => _compartiendo = true);
    try {
      final limite =
          _clave.currentContext!.findRenderObject() as RenderRepaintBoundary;
      // 360 x 640 a ratio 3 = 1080 x 1920, el tamaño de una historia
      final imagen = await limite.toImage(pixelRatio: 3.0);
      final datos = await imagen.toByteData(format: ui.ImageByteFormat.png);
      if (datos == null) throw Exception('No se pudo generar la imagen');

      final carpeta = await getTemporaryDirectory();
      final archivo = File('${carpeta.path}/workout_tracker_racha.png');
      await archivo.writeAsBytes(datos.buffer.asUint8List());

      await Share.shareXFiles(
        [XFile(archivo.path, mimeType: 'image/png')],
        text: 'Entrenamiento #${widget.total} · Workout Tracker',
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo compartir la imagen')),
      );
    } finally {
      if (mounted) setState(() => _compartiendo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Compartir')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 9 / 16,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: FittedBox(
                        child: SizedBox(
                          width: 360,
                          height: 640,
                          child: RepaintBoundary(
                            key: _clave,
                            child: _TarjetaHistoria(
                              sesion: widget.sesion,
                              total: widget.total,
                              racha: widget.racha,
                              dias: widget.dias,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Text(
                'En el menú elige Instagram y luego "Historia".',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _compartiendo ? null : _compartir,
                  icon: const Icon(Icons.ios_share),
                  label: Text(_compartiendo ? 'Preparando...' : 'Compartir'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaHistoria extends StatelessWidget {
  final Sesion sesion;
  final int total;
  final int racha;
  final Set<int> dias;

  const _TarjetaHistoria({
    required this.sesion,
    required this.total,
    required this.racha,
    required this.dias,
  });

  @override
  Widget build(BuildContext context) {
    final series =
        sesion.ejercicios.fold<int>(0, (a, e) => a + e.series.length);

    return MediaQuery.withNoTextScaling(
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF151415), Color(0xFF080808)],
          ),
        ),
        padding: const EdgeInsets.fromLTRB(28, 44, 28, 32),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: AppTheme.crema),
          child: Column(
            children: [
              Image.asset('assets/logo.png', width: 130),
              const SizedBox(height: 10),
              const Text(
                'WORKOUT TRACKER',
                style: TextStyle(
                  color: AppTheme.metal,
                  letterSpacing: 4,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              const Text(
                'ENTRENAMIENTO',
                style: TextStyle(
                  color: AppTheme.metal,
                  letterSpacing: 3,
                  fontSize: 14,
                ),
              ),
              Text(
                '#$total',
                style: const TextStyle(
                  fontSize: 84,
                  fontWeight: FontWeight.w800,
                  height: 1.05,
                  color: AppTheme.crema,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                sesion.rutinaNombre,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  color: Color(0xFFEDEDE8),
                ),
              ),
              const Spacer(),
              _RachaHistoria(racha: racha, dias: dias),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _EstadisticaHistoria(
                      valor: formatoTiempo(
                          Duration(seconds: sesion.duracionSegundos)),
                      titulo: 'Duración',
                    ),
                  ),
                  Expanded(
                    child: _EstadisticaHistoria(
                      valor: '${sesion.ejercicios.length}',
                      titulo: 'Ejercicios',
                    ),
                  ),
                  Expanded(
                    child: _EstadisticaHistoria(
                      valor: '$series',
                      titulo: 'Series',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                fechaCorta(DateTime.now()),
                style: const TextStyle(color: AppTheme.metal, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const _letrasSemana = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

class _RachaHistoria extends StatelessWidget {
  final int racha;
  final Set<int> dias;

  const _RachaHistoria({required this.racha, required this.dias});

  @override
  Widget build(BuildContext context) {
    final hoy = DateTime.now().weekday;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF161616),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF2C2C2A)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.local_fire_department,
                  color: AppTheme.crema, size: 30),
              const SizedBox(width: 8),
              Text(
                racha == 1 ? '1 semana de racha' : '$racha semanas de racha',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.crema,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (int d = 1; d <= 7; d++)
                Column(
                  children: [
                    Text(
                      _letrasSemana[d - 1],
                      style: const TextStyle(
                          color: AppTheme.metal, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: dias.contains(d) ? AppTheme.crema : null,
                        border: Border.all(
                          color: d == hoy
                              ? AppTheme.crema
                              : const Color(0xFF3A3A37),
                          width: d == hoy ? 2 : 1,
                        ),
                      ),
                      child: dias.contains(d)
                          ? const Icon(Icons.check,
                              size: 20, color: Color(0xFF1C1814))
                          : null,
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EstadisticaHistoria extends StatelessWidget {
  final String valor;
  final String titulo;

  const _EstadisticaHistoria({required this.valor, required this.titulo});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          valor,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppTheme.crema,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          titulo,
          style: const TextStyle(color: AppTheme.metal, fontSize: 12),
        ),
      ],
    );
  }
}