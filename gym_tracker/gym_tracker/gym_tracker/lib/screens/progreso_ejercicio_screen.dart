import 'dart:math';

import 'package:flutter/material.dart';

import '../models/rutina.dart';
import '../services/almacen.dart';
import '../utils/formato.dart';
import '../utils/progreso.dart';
import '../utils/unidades.dart';

enum _Metrica { peso, rm, volumen }

class ProgresoEjercicioScreen extends StatefulWidget {
  final Ejercicio ejercicio;

  const ProgresoEjercicioScreen({super.key, required this.ejercicio});

  @override
  State<ProgresoEjercicioScreen> createState() =>
      _ProgresoEjercicioScreenState();
}

class _ProgresoEjercicioScreenState extends State<ProgresoEjercicioScreen> {
  final _almacen = Almacen();
  List<RegistroEjercicio> _registros = [];
  bool _cargando = true;
  _Metrica _metrica = _Metrica.peso;

  bool get _usaCronometro => widget.ejercicio.usaCronometro;

  /// Ejercicios con el peso del cuerpo: se miden en repeticiones.
  bool get _sinPeso =>
      !_usaCronometro && _registros.every((r) => r.pesoMax == 0);

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final sesiones = await _almacen.cargarSesiones();
    if (!mounted) return;
    setState(() {
      _registros = registrosDe(sesiones, widget.ejercicio.id);
      _cargando = false;
    });
  }

  /// Valor que se dibuja en la gráfica.
  double _valor(RegistroEjercicio r) {
    if (_usaCronometro) return r.segundos.toDouble();
    if (_sinPeso) return r.repsMax.toDouble();
    switch (_metrica) {
      case _Metrica.peso:
        return r.pesoMax;
      case _Metrica.rm:
        return r.unRmEstimado;
      case _Metrica.volumen:
        return r.volumen;
    }
  }

  /// Valor con el que se detectan los récords (no depende de la métrica elegida).
  double _valorRecord(RegistroEjercicio r) {
    if (_usaCronometro) return r.segundos.toDouble();
    if (_sinPeso) return r.repsMax.toDouble();
    return r.pesoMax;
  }

  String _formatoValor(double v) {
    if (_usaCronometro) return '${formatoNumero((v / 60 * 10).round() / 10)} min';
    if (_sinPeso) return '${v.round()} rep';
    return Unidades.texto(v);
  }

  RegistroEjercicio _mejor(double Function(RegistroEjercicio) f) =>
      _registros.reduce((a, b) => f(b) > f(a) ? b : a);

  /// Posiciones de los entrenamientos en los que superaste tu mejor marca.
  Set<int> _recordsPorFecha() {
    final prs = <int>{};
    double mejor = 0;
    for (int i = 0; i < _registros.length; i++) {
      final v = _valorRecord(_registros[i]);
      if (v > mejor) {
        if (i > 0) prs.add(i);
        mejor = v;
      }
    }
    return prs;
  }

    String _resumenSeries(RegistroEjercicio r) {
    return r.series.map((s) {
      if (_usaCronometro) {
        return s.segundos > 0
            ? formatoTiempo(Duration(seconds: s.segundos))
            : 'Completada';
      }
      final prefijo = s.lado == null ? '' : '${s.lado == 'izq' ? 'I' : 'D'} ';
      if (s.peso == 0) return '$prefijo${s.reps} reps';
      return '$prefijo${Unidades.numero(s.peso)}×${s.reps}';
    }).join('  ·  ');
  }

  Widget _fila(Widget a, Widget b) => Row(
        children: [Expanded(child: a), Expanded(child: b)],
      );

  List<Widget> _tarjetasRecords() {
    final entrenamientos = _Record(
      titulo: 'Entrenamientos',
      valor: '${_registros.length}',
      detalle: 'con este ejercicio',
    );
    final ultima = _Record(
      titulo: 'Última vez',
      valor: diaMes(_registros.last.fecha),
      detalle: '${_registros.last.fecha.year}',
    );

    if (_usaCronometro) {
      final mejor = _mejor((r) => r.segundos.toDouble());
      final total = _registros.fold<int>(0, (a, r) => a + r.segundos);
      return [
        _fila(
          _Record(
            titulo: 'Mejor tiempo',
            valor: formatoTiempo(Duration(seconds: mejor.segundos)),
            detalle: fechaCorta(mejor.fecha),
          ),
          _Record(
            titulo: 'Tiempo acumulado',
            valor: formatoTiempo(Duration(seconds: total)),
            detalle: 'en total',
          ),
        ),
        _fila(entrenamientos, ultima),
      ];
    }

    if (_sinPeso) {
      final mejor = _mejor((r) => r.repsMax.toDouble());
      final total = _registros.fold<int>(0, (a, r) => a + r.repsTotal);
      return [
        _fila(
          _Record(
            titulo: 'Máx. en una serie',
            valor: '${mejor.repsMax} reps',
            detalle: fechaCorta(mejor.fecha),
          ),
          _Record(
            titulo: 'Repeticiones totales',
            valor: '$total',
            detalle: 'acumuladas',
          ),
        ),
        _fila(entrenamientos, ultima),
      ];
    }

    final mejorPeso = _mejor((r) => r.pesoMax);
    final mejorRm = _mejor((r) => r.unRmEstimado);
    final mejorVol = _mejor((r) => r.volumen);
    return [
      _fila(
        _Record(
          titulo: 'Peso máximo',
          valor: Unidades.texto(mejorPeso.pesoMax),
          detalle: fechaCorta(mejorPeso.fecha),
        ),
        _Record(
          titulo: '1RM estimado',
          valor: Unidades.texto(mejorRm.unRmEstimado),
          detalle: fechaCorta(mejorRm.fecha),
        ),
      ),
      _fila(
        _Record(
          titulo: 'Mejor volumen',
          valor: Unidades.texto(mejorVol.volumen),
          detalle: 'en una sesión · ${diaMes(mejorVol.fecha)}',
        ),
        entrenamientos,
      ),
    ];
  }

  Widget _tarjetaGrafica() {
    final valores = _registros.map(_valor).toList();
    final fechas = _registros.map((r) => r.fecha).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Evolución', style: Theme.of(context).textTheme.titleMedium),
            if (!_usaCronometro && !_sinPeso) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<_Metrica>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: _Metrica.peso, label: Text('Peso')),
                    ButtonSegment(value: _Metrica.rm, label: Text('1RM')),
                    ButtonSegment(
                        value: _Metrica.volumen, label: Text('Volumen')),
                  ],
                  selected: {_metrica},
                  onSelectionChanged: (s) =>
                      setState(() => _metrica = s.first),
                ),
              ),
            ],
            const SizedBox(height: 12),
            _Grafica(valores: valores, fechas: fechas, formato: _formatoValor),
            if (_registros.length == 1)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Con más entrenamientos verás aquí tu evolución.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final prs = _registros.isEmpty ? <int>{} : _recordsPorFecha();

    return Scaffold(
      appBar: AppBar(title: Text(widget.ejercicio.nombre)),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _registros.isEmpty
              ? const Center(
                  child: Text('Aún no hay datos de este ejercicio.'),
                )
              : ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                      child: Text(
                        widget.ejercicio.musculos,
                        style: tema.textTheme.bodySmall,
                      ),
                    ),
                    ..._tarjetasRecords(),
                    _tarjetaGrafica(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                      child: Text(
                        'Historial del ejercicio',
                        style: tema.textTheme.titleSmall?.copyWith(
                          color: tema.colorScheme.primary,
                        ),
                      ),
                    ),
                    Card(
                      child: Column(
                        children: [
                          for (int i = _registros.length - 1; i >= 0; i--)
                            ListTile(
                              leading: prs.contains(i)
                                  ? Icon(Icons.emoji_events,
                                      color: tema.colorScheme.primary)
                                  : const SizedBox(width: 24),
                              title: Text(
                                  mayuscula(fechaLarga(_registros[i].fecha))),
                              subtitle: Text(_resumenSeries(_registros[i])),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
    );
  }
}

class _Record extends StatelessWidget {
  final String titulo;
  final String valor;
  final String detalle;

  const _Record({
    required this.titulo,
    required this.valor,
    required this.detalle,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo, style: tema.textTheme.bodySmall),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                valor,
                style: tema.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: tema.colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(detalle, style: tema.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _Grafica extends StatelessWidget {
  final List<double> valores;
  final List<DateTime> fechas;
  final String Function(double) formato;

  const _Grafica({
    required this.valores,
    required this.fechas,
    required this.formato,
  });

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return SizedBox(
      height: 210,
      child: CustomPaint(
        size: Size.infinite,
        painter: _PintorGrafica(
          valores: valores,
          fechas: fechas,
          formato: formato,
          linea: colores.primary,
          ejes: colores.outlineVariant,
          texto: colores.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _PintorGrafica extends CustomPainter {
  final List<double> valores;
  final List<DateTime> fechas;
  final String Function(double) formato;
  final Color linea;
  final Color ejes;
  final Color texto;

  _PintorGrafica({
    required this.valores,
    required this.fechas,
    required this.formato,
    required this.linea,
    required this.ejes,
    required this.texto,
  });

  void _escribir(
    Canvas canvas,
    String contenido,
    Offset pos, {
    bool derecha = false,
    bool centrado = false,
    Color? color,
    FontWeight? peso,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: contenido,
        style: TextStyle(color: color ?? texto, fontSize: 11, fontWeight: peso),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    var dx = pos.dx;
    if (derecha) dx -= tp.width;
    if (centrado) dx -= tp.width / 2;
    tp.paint(canvas, Offset(dx, pos.dy - tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    const izq = 56.0;
    const der = 24.0;
    const arriba = 16.0;
    const abajo = 30.0;

    final ancho = size.width - izq - der;
    final alto = size.height - arriba - abajo;
    if (valores.isEmpty || ancho <= 0 || alto <= 0) return;

    var minV = valores.reduce(min);
    var maxV = valores.reduce(max);
    if (minV == maxV) {
      final base = maxV == 0 ? 1.0 : maxV * 0.1;
      minV -= base;
      maxV += base;
    } else {
      final margen = (maxV - minV) * 0.15;
      minV -= margen;
      maxV += margen;
    }
    if (minV < 0) minV = 0;

    double x(int i) => valores.length == 1
        ? izq + ancho / 2
        : izq + ancho * i / (valores.length - 1);
    double y(double v) => arriba + alto * (1 - (v - minV) / (maxV - minV));

    // Líneas guía y valores del eje vertical
    final pincelEjes = Paint()
      ..color = ejes
      ..strokeWidth = 1;
    for (int i = 0; i <= 3; i++) {
      final yy = arriba + alto * i / 3;
      canvas.drawLine(Offset(izq, yy), Offset(izq + ancho, yy), pincelEjes);
      final v = maxV - (maxV - minV) * i / 3;
      _escribir(canvas, formato(v), Offset(izq - 6, yy), derecha: true);
    }

    // Línea de evolución
    if (valores.length > 1) {
      final pincelLinea = Paint()
        ..color = linea
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round;
      final camino = Path()..moveTo(x(0), y(valores[0]));
      for (int i = 1; i < valores.length; i++) {
        camino.lineTo(x(i), y(valores[i]));
      }
      canvas.drawPath(camino, pincelLinea);
    }

    // Puntos
    final puntos = Paint()..color = linea;
    for (int i = 0; i < valores.length; i++) {
      final radio = i == valores.length - 1 ? 5.5 : 4.0;
      canvas.drawCircle(Offset(x(i), y(valores[i])), radio, puntos);
    }

    // Valor del último punto
    final ultimo = valores.length - 1;
    _escribir(
      canvas,
      formato(valores[ultimo]),
      Offset(x(ultimo), y(valores[ultimo]) - 14),
      centrado: true,
      color: linea,
      peso: FontWeight.bold,
    );

    // Primera y última fecha
    _escribir(canvas, diaMes(fechas.first), Offset(x(0), size.height - 8),
        centrado: true);
    if (valores.length > 1) {
      _escribir(canvas, diaMes(fechas.last), Offset(x(ultimo), size.height - 8),
          centrado: true);
    }
  }

  @override
  bool shouldRepaint(covariant _PintorGrafica old) => true;
}