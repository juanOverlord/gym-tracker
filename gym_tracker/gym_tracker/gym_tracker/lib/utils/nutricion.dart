import '../models/habito.dart';
import '../models/nutricion.dart';

typedef RegistrosNutricion = Map<String, Map<String, RegistroComida>>;

const List<String> _nombresDias = [
  'lunes',
  'martes',
  'miércoles',
  'jueves',
  'viernes',
  'sábado',
  'domingo',
];

String nombreDiaSemana(int dia) => _nombresDias[dia - 1];

/// Comidas que tocan en esa fecha, ordenadas por hora. Vacío si es día libre.
List<Comida> comidasDelDia(
  List<Comida> comidas,
  ConfigNutricion config,
  DateTime fecha,
) {
  if (config.diasLibres.contains(fecha.weekday)) return [];
  return comidas.where((c) => c.aplicaEn(fecha)).toList()
    ..sort((a, b) => a.horaMin.compareTo(b.horaMin));
}

/// Cumplimiento del día, de 0 a 1, o null si ese día no hay menú.
/// Con [soloRegistradas] solo cuentan las comidas ya registradas
/// (sirve para hoy, para no penalizar lo que aún no toca).
double? cumplimientoDia(
  List<Comida> comidas,
  ConfigNutricion config,
  RegistrosNutricion registros,
  DateTime fecha, {
  bool soloRegistradas = false,
}) {
  var del = comidasDelDia(comidas, config, fecha);
  final reg = registros[claveFecha(fecha)] ?? const <String, RegistroComida>{};
  if (soloRegistradas) del = del.where((c) => reg.containsKey(c.id)).toList();
  if (del.isEmpty) return null;
  final suma =
      del.fold<double>(0, (a, c) => a + (reg[c.id]?.estado.peso ?? 0));
  return suma / del.length;
}

/// Un día cuenta como cumplido con 80% o más.
const double umbralDia = 0.8;

bool diaNutricionCumplido(double? cumplimiento) =>
    cumplimiento != null && cumplimiento >= umbralDia;

/// Cumplimiento de la semana (de lunes a hoy), solo con los días que tienen menú.
double? cumplimientoSemana(
  List<Comida> comidas,
  ConfigNutricion config,
  RegistrosNutricion registros,
  DateTime hoy,
) {
  final hoyDia = DateTime(hoy.year, hoy.month, hoy.day);
  final lunes = DateTime(hoy.year, hoy.month, hoy.day - (hoy.weekday - 1));
  var suma = 0.0;
  var n = 0;
  for (int i = 0; i < 7; i++) {
    final d = DateTime(lunes.year, lunes.month, lunes.day + i);
    if (d.isAfter(hoyDia)) break;
    final c = cumplimientoDia(
      comidas,
      config,
      registros,
      d,
      soloRegistradas: d == hoyDia,
    );
    if (c != null) {
      suma += c;
      n++;
    }
  }
  return n == 0 ? null : suma / n;
}

/// Días seguidos cumplidos. Los días libres o sin menú no suman ni rompen la
/// racha. Si hoy aún no se cumple, la racha cuenta desde ayer.
int rachaNutricion(
  List<Comida> comidas,
  ConfigNutricion config,
  RegistrosNutricion registros,
  DateTime hoy,
) {
  DateTime anterior(DateTime d) => DateTime(d.year, d.month, d.day - 1);

  var dia = DateTime(hoy.year, hoy.month, hoy.day);
  if (!diaNutricionCumplido(cumplimientoDia(comidas, config, registros, dia))) {
    dia = anterior(dia);
  }

  var racha = 0;
  for (int i = 0; i < 400; i++) {
    final c = cumplimientoDia(comidas, config, registros, dia);
    if (c == null) {
      dia = anterior(dia);
      continue;
    }
    if (c >= umbralDia) {
      racha++;
      dia = anterior(dia);
    } else {
      break;
    }
  }
  return racha;
}

/// Da de baja una comida: desde ayer ya no cuenta. Si se creó hoy, se borra
/// del todo (devuelve null).
Comida? darDeBaja(Comida c) {
  final hoy = DateTime.now();
  if (c.desde == claveFecha(hoy)) return null;
  final ayer = DateTime(hoy.year, hoy.month, hoy.day - 1);
  return c.conHasta(claveFecha(ayer));
}

/// Da de baja todas las comidas vigentes de un día de la semana.
List<Comida> darDeBajaDia(List<Comida> lista, int dia) {
  final resultado = <Comida>[];
  for (final c in lista) {
    if (c.dia == dia && c.hasta == null) {
      final baja = darDeBaja(c);
      if (baja != null) resultado.add(baja);
    } else {
      resultado.add(c);
    }
  }
  return resultado;
}

int _contadorIds = 0;

String nuevoIdComida() =>
    'c_${DateTime.now().microsecondsSinceEpoch}_${_contadorIds++}';