import 'dart:math';
import 'package:flutter/material.dart';
import '../models/rutina.dart';
import '../models/sesion.dart';
import '../services/almacen.dart';
import '../utils/formato.dart';
import '../utils/racha.dart';

class _Conteo {
  int principal = 0;
  int secundario = 0;
  int get total => principal + secundario;
}

class _DatosSemana {
  final Map<String, _Conteo> conteos;
  final Map<String, int> tiempos; // segundos por tipo con cronómetro
  final int entrenamientos;

  _DatosSemana(this.conteos, this.tiempos, this.entrenamientos);
}

/// Series completadas por músculo en una semana, con flechas para ver
/// semanas anteriores.
class MusculosSemana extends StatefulWidget {
  final List<Sesion> sesiones;

  const MusculosSemana({super.key, required this.sesiones});

  @override
  State<MusculosSemana> createState() => _MusculosSemanaState();
}

class _MusculosSemanaState extends State<MusculosSemana> {
  /// Cuántas semanas hacia atrás se está viendo (0 = esta semana).
  int _atras = 0;

  static final List<String> _grupos =
      Almacen.grupos.where((g) => !gruposCronometro.contains(g)).toList();

  DateTime _inicioDe(int atras) {
    final base = inicioSemana(DateTime.now());
    return DateTime(base.year, base.month, base.day - 7 * atras);
  }

  /// Cuántas semanas hay hacia atrás hasta el primer entrenamiento.
  int get _maxAtras {
    if (widget.sesiones.isEmpty) return 0;
    final primera = widget.sesiones
        .map((s) => inicioSemana(s.inicio))
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final dias = inicioSemana(DateTime.now()).difference(primera).inDays;
    return max(0, (dias / 7).round());
  }

  _DatosSemana _calcular(DateTime semana) {
    final conteos = {for (final g in _grupos) g: _Conteo()};
    final tiempos = <String, int>{};
    var entrenamientos = 0;

    for (final s in widget.sesiones) {
      if (inicioSemana(s.inicio) != semana) continue;
      entrenamientos++;
      for (final e in s.ejercicios) {
        if (e.ejercicio.usaCronometro) {
          final segundos = e.series.fold<int>(0, (a, x) => a + x.segundos);
          final grupo = e.ejercicio.grupo;
          tiempos[grupo] = (tiempos[grupo] ?? 0) + segundos;
          continue;
        }
                // En unilaterales se cuenta un solo lado: es por extremidad
        final n = e.ejercicio.unilateral
            ? e.series.where((x) => x.lado != 'der').length
            : e.series.length;
        final principal = conteos[e.ejercicio.grupo];
        if (principal != null) principal.principal += n;
        for (final sec in e.ejercicio.secundarios) {
          final c = conteos[sec];
          if (c != null) c.secundario += n;
        }
      }
    }
    return _DatosSemana(conteos, tiempos, entrenamientos);
  }

  IconData _iconoTiempo(String grupo) {
    switch (grupo) {
      case 'Cardio':
        return Icons.directions_run;
      case 'Calentamiento':
        return Icons.whatshot;
      default:
        return Icons.self_improvement;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;

    final maxAtras = _maxAtras;
    final atras = min(_atras, maxAtras);
    final semana = _inicioDe(atras);
    final fin = DateTime(semana.year, semana.month, semana.day + 6);
    final datos = _calcular(semana);

    final titulo = atras == 0
        ? 'Esta semana'
        : atras == 1
            ? 'Semana pasada'
            : 'Hace $atras semanas';

    final maxTotal =
        datos.conteos.values.fold<int>(0, (a, c) => max(a, c.total));
    final escala = max(maxTotal, 10);
    final sinTrabajar =
        _grupos.where((g) => datos.conteos[g]!.total == 0).toList();
    final colorSecundario = colores.secondary.withAlpha(170);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Músculos trabajados', style: tema.textTheme.titleMedium),
            Text(
              'Series completadas en la semana',
              style: tema.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton(
                  tooltip: 'Semana anterior',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.chevron_left),
                  onPressed: atras < maxAtras
                      ? () => setState(() => _atras = atras + 1)
                      : null,
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(titulo, style: tema.textTheme.titleSmall),
                      Text(
                        '${diaMes(semana)} - ${diaMes(fin)}',
                        style: tema.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Semana siguiente',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.chevron_right),
                  onPressed: atras > 0
                      ? () => setState(() => _atras = atras - 1)
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (datos.entrenamientos == 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: Text(
                    atras == 0
                        ? 'Aún no has entrenado esta semana.'
                        : 'No entrenaste esta semana.',
                    style: tema.textTheme.bodySmall,
                  ),
                ),
              )
            else ...[
              for (final g in _grupos)
                _FilaMusculo(
                  grupo: g,
                  principal: datos.conteos[g]!.principal,
                  secundario: datos.conteos[g]!.secundario,
                  escala: escala,
                  colorPrincipal: colores.primary,
                  colorSecundario: colorSecundario,
                  colorFondo: colores.outlineVariant.withAlpha(70),
                ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: colores.primary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text('Músculo principal', style: tema.textTheme.bodySmall),
                  const SizedBox(width: 16),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: colorSecundario,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text('Secundario', style: tema.textTheme.bodySmall),
                ],
              ),
              if (sinTrabajar.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Sin trabajar: ${sinTrabajar.join(', ')}',
                    style: tema.textTheme.bodySmall,
                  ),
                ),
              for (final g in gruposCronometro)
                if ((datos.tiempos[g] ?? 0) > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      children: [
                        Icon(_iconoTiempo(g),
                            size: 16, color: colores.secondary),
                        const SizedBox(width: 6),
                        Text(
                          '$g: ${(datos.tiempos[g]! / 60).ceil()} min',
                          style: tema.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FilaMusculo extends StatelessWidget {
  final String grupo;
  final int principal;
  final int secundario;
  final int escala;
  final Color colorPrincipal;
  final Color colorSecundario;
  final Color colorFondo;

  const _FilaMusculo({
    required this.grupo,
    required this.principal,
    required this.secundario,
    required this.escala,
    required this.colorPrincipal,
    required this.colorSecundario,
    required this.colorFondo,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 84,
            child: Text(
              grupo,
              style: tema.textTheme.bodySmall,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, caja) {
                final ancho = caja.maxWidth;
                return SizedBox(
                  width: ancho,
                  height: 14,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Stack(
                      children: [
                        Positioned.fill(child: ColoredBox(color: colorFondo)),
                        Row(
                          children: [
                            SizedBox(
                              width: ancho * principal / escala,
                              height: 14,
                              child: ColoredBox(color: colorPrincipal),
                            ),
                            SizedBox(
                              width: ancho * secundario / escala,
                              height: 14,
                              child: ColoredBox(color: colorSecundario),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 52,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$principal',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: colores.onSurface,
                    ),
                  ),
                  if (secundario > 0)
                    TextSpan(
                      text: ' +$secundario',
                      style: TextStyle(color: colores.onSurfaceVariant),
                    ),
                ],
              ),
              style: tema.textTheme.bodySmall,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}