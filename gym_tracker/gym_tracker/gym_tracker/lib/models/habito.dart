/// Clave de una fecha para guardar su registro. Ejemplo: "2026-11-23".
String claveFecha(DateTime f) =>
    '${f.year.toString().padLeft(4, '0')}-'
    '${f.month.toString().padLeft(2, '0')}-'
    '${f.day.toString().padLeft(2, '0')}';

class Habito {
  final String id;
  final String nombre;
  final String creado; // fecha desde la que cuenta el hábito
  final bool contador; // false = sí o no, true = contador con meta diaria
  final int meta; // meta diaria (1 en los de sí o no)
  final String unidad; // texto del contador: vasos, comidas...
  final List<int> dias; // 1 = lunes ... 7 = domingo

  const Habito({
    required this.id,
    required this.nombre,
    required this.creado,
    this.contador = false,
    this.meta = 1,
    this.unidad = '',
    this.dias = const [1, 2, 3, 4, 5, 6, 7],
  });

  /// El hábito se pide en esa fecha si toca ese día y ya existía.
  bool aplicaEn(DateTime fecha) =>
      dias.contains(fecha.weekday) && claveFecha(fecha).compareTo(creado) >= 0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'creado': creado,
        'contador': contador,
        'meta': meta,
        'unidad': unidad,
        'dias': dias,
      };

  factory Habito.fromJson(Map<String, dynamic> j) => Habito(
        id: j['id'] as String,
        nombre: j['nombre'] as String,
        creado: j['creado'] as String? ?? '0000-01-01',
        contador: j['contador'] as bool? ?? false,
        meta: j['meta'] as int? ?? 1,
        unidad: j['unidad'] as String? ?? '',
        dias: (j['dias'] as List?)?.map((e) => e as int).toList() ??
            const [1, 2, 3, 4, 5, 6, 7],
      );
}

/// Todo lo registrado en un día: agua, sueño, peso y hábitos propios.
class RegistroDia {
  int aguaMl;
  int? dormirMin; // hora de dormir, en minutos desde la medianoche
  int? despertarMin; // hora de despertar, en minutos desde la medianoche
  int calidadSueno; // 0 = sin calificar, 1 a 5
  double? pesoKg;
  Map<String, int> habitos; // id del hábito -> valor del día

  RegistroDia({
    this.aguaMl = 0,
    this.dormirMin,
    this.despertarMin,
    this.calidadSueno = 0,
    this.pesoKg,
    Map<String, int>? habitos,
  }) : habitos = habitos ?? {};

  /// Minutos dormidos (cruza la medianoche si despertaste "antes" de dormirte).
  int get suenoMin {
    final d = dormirMin;
    final a = despertarMin;
    if (d == null || a == null) return 0;
    var diff = a - d;
    if (diff < 0) diff += 1440;
    return diff;
  }

  Map<String, dynamic> toJson() => {
        'aguaMl': aguaMl,
        'dormirMin': dormirMin,
        'despertarMin': despertarMin,
        'calidadSueno': calidadSueno,
        'pesoKg': pesoKg,
        'habitos': habitos,
      };

  factory RegistroDia.fromJson(Map<String, dynamic> j) => RegistroDia(
        aguaMl: j['aguaMl'] as int? ?? 0,
        dormirMin: j['dormirMin'] as int?,
        despertarMin: j['despertarMin'] as int?,
        calidadSueno: j['calidadSueno'] as int? ?? 0,
        pesoKg: (j['pesoKg'] as num?)?.toDouble(),
        habitos: (j['habitos'] as Map?)
                ?.map((k, v) => MapEntry(k as String, v as int)) ??
            {},
      );
}