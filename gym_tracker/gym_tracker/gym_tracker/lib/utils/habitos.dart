import '../models/ajustes.dart';
import '../models/habito.dart';

String litrosTexto(int ml) {
  final l = ml / 1000;
  if (l == l.roundToDouble()) return '${l.toInt()}';
  return l.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
}

String horasMinTexto(int min) {
  final h = min ~/ 60;
  final m = min % 60;
  if (h == 0) return '$m min';
  return m == 0 ? '$h h' : '$h h $m min';
}

/// Hora del día a partir de minutos desde la medianoche. Ejemplo: "23:10".
String horaTexto(int min) =>
    '${(min ~/ 60).toString().padLeft(2, '0')}:${(min % 60).toString().padLeft(2, '0')}';

bool habitoCumplido(Habito h, RegistroDia? r) =>
    (r?.habitos[h.id] ?? 0) >= h.meta;

class ProgresoDia {
  final int hechos;
  final int total;

  const ProgresoDia(this.hechos, this.total);
}

/// Cuántos hábitos se cumplieron ese día: agua, sueño y los hábitos propios
/// que tocaban.
ProgresoDia progresoDia(
  RegistroDia? registro,
  List<Habito> habitos,
  Ajustes ajustes,
  DateTime fecha,
) {
  var hechos = 0;
  var total = 2;
  if ((registro?.aguaMl ?? 0) >= ajustes.metaAguaMl) hechos++;
  if ((registro?.suenoMin ?? 0) >= ajustes.metaSuenoMin) hechos++;
  for (final h in habitos) {
    if (!h.aplicaEn(fecha)) continue;
    total++;
    if (habitoCumplido(h, registro)) hechos++;
  }
  return ProgresoDia(hechos, total);
}

/// Un día cuenta como cumplido solo si se cumplió todo.
bool diaCumplido({
  required RegistroDia? registro,
  required List<Habito> habitos,
  required Ajustes ajustes,
  required DateTime fecha,
}) {
  if (registro == null) return false;
  final p = progresoDia(registro, habitos, ajustes, fecha);
  return p.hechos == p.total;
}

/// Días seguidos cumplidos. Si hoy aún no se cumple todo, la racha cuenta
/// desde ayer (no se rompe hasta que termine el día).
int rachaHabitos(
  Map<String, RegistroDia> registros,
  List<Habito> habitos,
  Ajustes ajustes,
  DateTime hoy,
) {
  DateTime anterior(DateTime d) => DateTime(d.year, d.month, d.day - 1);

  bool cumple(DateTime d) => diaCumplido(
        registro: registros[claveFecha(d)],
        habitos: habitos,
        ajustes: ajustes,
        fecha: d,
      );

  var dia = DateTime(hoy.year, hoy.month, hoy.day);
  if (!cumple(dia)) dia = anterior(dia);
  var racha = 0;
  while (cumple(dia)) {
    racha++;
    dia = anterior(dia);
  }
  return racha;
}