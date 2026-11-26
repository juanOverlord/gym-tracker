import 'dart:math';

import 'package:flutter/material.dart';

import '../utils/formato.dart';

/// Gráfica de línea sencilla: un punto por registro, con valores a la
/// izquierda y primera y última fecha abajo.
class GraficaLineas extends StatelessWidget {
  final List<double> valores;
  final List<DateTime> fechas;
  final String Function(double) formato;

  const GraficaLineas({
    super.key,
    required this.valores,
    required this.fechas,
    required this.formato,
  });

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return SizedBox(
      height: 190,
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
    const izq = 48.0;
    const der = 24.0;
    const arriba = 16.0;
    const abajo = 30.0;

    final ancho = size.width - izq - der;
    final alto = size.height - arriba - abajo;
    if (valores.isEmpty || ancho <= 0 || alto <= 0) return;

    var minV = valores.reduce(min);
    var maxV = valores.reduce(max);
    if (minV == maxV) {
      final base = maxV == 0 ? 1.0 : maxV * 0.05;
      minV -= base;
      maxV += base;
    } else {
      final margen = (maxV - minV) * 0.15;
      minV -= margen;
      maxV += margen;
    }

    double x(int i) => valores.length == 1
        ? izq + ancho / 2
        : izq + ancho * i / (valores.length - 1);
    double y(double v) => arriba + alto * (1 - (v - minV) / (maxV - minV));

    final pincelEjes = Paint()
      ..color = ejes
      ..strokeWidth = 1;
    for (int i = 0; i <= 3; i++) {
      final yy = arriba + alto * i / 3;
      canvas.drawLine(Offset(izq, yy), Offset(izq + ancho, yy), pincelEjes);
      final v = maxV - (maxV - minV) * i / 3;
      _escribir(canvas, formato(v), Offset(izq - 6, yy), derecha: true);
    }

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

    final puntos = Paint()..color = linea;
    for (int i = 0; i < valores.length; i++) {
      final radio = i == valores.length - 1 ? 5.5 : 3.5;
      canvas.drawCircle(Offset(x(i), y(valores[i])), radio, puntos);
    }

    final ultimo = valores.length - 1;
    _escribir(
      canvas,
      formato(valores[ultimo]),
      Offset(x(ultimo), y(valores[ultimo]) - 14),
      centrado: true,
      color: linea,
      peso: FontWeight.bold,
    );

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