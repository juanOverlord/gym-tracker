import 'rutina.dart';

class Serie {
  double peso;
  int reps;
  bool completada;
  String? lado; // 'izq' o 'der' en ejercicios unilaterales; null en los demás
  int _ms; // tiempo acumulado en milisegundos (ejercicios con cronómetro)
  DateTime? corriendoDesde; // solo en memoria: cronómetro en marcha

  Serie({
    this.peso = 0,
    this.reps = 0,
    this.completada = false,
    this.lado,
    int segundos = 0,
  }) : _ms = segundos * 1000;

  int get segundos => _ms ~/ 1000;
  set segundos(int valor) => _ms = valor * 1000;

  /// Tiempo acumulado más el que lleva corriendo ahora mismo.
  int get segundosActuales {
    final desde = corriendoDesde;
    final extra =
        desde == null ? 0 : DateTime.now().difference(desde).inMilliseconds;
    return (_ms + extra) ~/ 1000;
  }

  void iniciar() {
    corriendoDesde ??= DateTime.now();
  }

  void pausar() {
    final desde = corriendoDesde;
    if (desde == null) return;
    _ms += DateTime.now().difference(desde).inMilliseconds;
    corriendoDesde = null;
  }

  Map<String, dynamic> toJson() => {
        'peso': peso,
        'reps': reps,
        'completada': completada,
        'lado': lado,
        'segundos': segundosActuales,
      };

  factory Serie.fromJson(Map<String, dynamic> j) => Serie(
        peso: (j['peso'] as num).toDouble(),
        reps: j['reps'] as int,
        completada: j['completada'] as bool,
        lado: j['lado'] as String?,
        segundos: j['segundos'] as int? ?? 0,
      );
}

class EjercicioSesion {
  final Ejercicio ejercicio;
  final List<Serie> series;
  String nota;
  int descansoSegundos;
  bool descansoPorLado; // unilateral: descansar después de cada lado

  EjercicioSesion({
    required this.ejercicio,
    required this.series,
    this.nota = '',
    this.descansoSegundos = 90,
    this.descansoPorLado = false,
  });

  Map<String, dynamic> toJson() => {
        'ejercicio': ejercicio.toJson(),
        'series': series.map((s) => s.toJson()).toList(),
        'nota': nota,
        'descansoSegundos': descansoSegundos,
        'descansoPorLado': descansoPorLado,
      };

  factory EjercicioSesion.fromJson(Map<String, dynamic> j) => EjercicioSesion(
        ejercicio: Ejercicio.fromJson(j['ejercicio'] as Map<String, dynamic>),
        series: (j['series'] as List)
            .map((s) => Serie.fromJson(s as Map<String, dynamic>))
            .toList(),
        nota: j['nota'] as String? ?? '',
        descansoSegundos: j['descansoSegundos'] as int? ?? 90,
        descansoPorLado: j['descansoPorLado'] as bool? ?? false,
      );
}

class Sesion {
  final String id;
  final String rutinaNombre;
  final DateTime inicio;
  final int duracionSegundos;
  final List<EjercicioSesion> ejercicios;

  Sesion({
    required this.id,
    required this.rutinaNombre,
    required this.inicio,
    required this.duracionSegundos,
    required this.ejercicios,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'rutinaNombre': rutinaNombre,
        'inicio': inicio.toIso8601String(),
        'duracionSegundos': duracionSegundos,
        'ejercicios': ejercicios.map((e) => e.toJson()).toList(),
      };

  factory Sesion.fromJson(Map<String, dynamic> j) => Sesion(
        id: j['id'] as String,
        rutinaNombre: j['rutinaNombre'] as String,
        inicio: DateTime.parse(j['inicio'] as String),
        duracionSegundos: j['duracionSegundos'] as int,
        ejercicios: (j['ejercicios'] as List)
            .map((e) => EjercicioSesion.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}