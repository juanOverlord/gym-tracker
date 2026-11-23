String formatoTiempo(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return h > 0 ? '$h:$m:$s' : '$m:$s';
}

String formatoNumero(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toString();

String formatoDescanso(int segundos) {
  if (segundos == 0) return 'Sin descanso';
  final m = segundos ~/ 60;
  final s = segundos % 60;
  if (m == 0) return '$s s';
  if (s == 0) return '$m min';
  return '$m min $s s';
}

const _meses = [
  'ene', 'feb', 'mar', 'abr', 'may', 'jun',
  'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
];

String fechaCorta(DateTime f) => '${f.day} ${_meses[f.month - 1]} ${f.year}';

const _mesesLargos = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];

const _diasSemana = [
  'lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo',
];

String nombreMes(int mes) => _mesesLargos[mes - 1];

/// Ejemplo: "lunes 16 de noviembre"
String fechaLarga(DateTime f) =>
    '${_diasSemana[f.weekday - 1]} ${f.day} de ${_mesesLargos[f.month - 1]}';

/// Ejemplo: "lunes 16 de noviembre de 2026"
String fechaCompleta(DateTime f) => '${fechaLarga(f)} de ${f.year}';

String horaCorta(DateTime f) =>
    '${f.hour.toString().padLeft(2, '0')}:${f.minute.toString().padLeft(2, '0')}';

String mayuscula(String texto) =>
    texto.isEmpty ? texto : texto[0].toUpperCase() + texto.substring(1);

/// Ejemplo: "16 nov"
String diaMes(DateTime f) => '${f.day} ${_meses[f.month - 1]}';