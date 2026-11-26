import 'habito.dart';

/// Cómo te fue con una comida del plan.
enum EstadoComida {
  cumpli('Cumplí', 1.0),
  parcial('Parcial', 0.5),
  cambie('Cambié', 0.5),
  no('No', 0.0);

  final String etiqueta;
  final double peso; // cuánto suma al cumplimiento, de 0 a 1

  const EstadoComida(this.etiqueta, this.peso);
}

/// Una comida del menú (desayuno, colación, comida, cena...) de un día de la semana.
class Comida {
  final String id;
  final int dia; // 1 = lunes ... 7 = domingo
  final String nombre;
  final int horaMin; // minutos desde la medianoche
  final String descripcion;
  final bool recordar;
  final int antesMin; // minutos de anticipación del aviso
  final String desde; // primera fecha en que cuenta (yyyy-MM-dd)
  final String? hasta; // última fecha en que cuenta; null = sigue vigente

  const Comida({
    required this.id,
    required this.dia,
    required this.nombre,
    required this.horaMin,
    required this.desde,
    this.descripcion = '',
    this.recordar = false,
    this.antesMin = 0,
    this.hasta,
  });

  /// La comida se pide en esa fecha si cae en su día y estaba vigente.
  bool aplicaEn(DateTime fecha) {
    if (fecha.weekday != dia) return false;
    final clave = claveFecha(fecha);
    if (clave.compareTo(desde) < 0) return false;
    final fin = hasta;
    return fin == null || clave.compareTo(fin) <= 0;
  }

  Comida conCambios({
    String? nombre,
    int? horaMin,
    String? descripcion,
    bool? recordar,
    int? antesMin,
  }) =>
      Comida(
        id: id,
        dia: dia,
        nombre: nombre ?? this.nombre,
        horaMin: horaMin ?? this.horaMin,
        descripcion: descripcion ?? this.descripcion,
        recordar: recordar ?? this.recordar,
        antesMin: antesMin ?? this.antesMin,
        desde: desde,
        hasta: hasta,
      );

  Comida conHasta(String fecha) => Comida(
        id: id,
        dia: dia,
        nombre: nombre,
        horaMin: horaMin,
        descripcion: descripcion,
        recordar: recordar,
        antesMin: antesMin,
        desde: desde,
        hasta: fecha,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'dia': dia,
        'nombre': nombre,
        'horaMin': horaMin,
        'descripcion': descripcion,
        'recordar': recordar,
        'antesMin': antesMin,
        'desde': desde,
        'hasta': hasta,
      };

  factory Comida.fromJson(Map<String, dynamic> j) => Comida(
        id: j['id'] as String,
        dia: j['dia'] as int,
        nombre: j['nombre'] as String,
        horaMin: j['horaMin'] as int,
        descripcion: j['descripcion'] as String? ?? '',
        recordar: j['recordar'] as bool? ?? false,
        antesMin: j['antesMin'] as int? ?? 0,
        desde: j['desde'] as String? ?? '0000-01-01',
        hasta: j['hasta'] as String?,
      );
}

/// Lo que registraste de una comida en un día.
class RegistroComida {
  final EstadoComida estado;
  final String nota;

  const RegistroComida(this.estado, [this.nota = '']);

  Map<String, dynamic> toJson() => {'estado': estado.name, 'nota': nota};

  factory RegistroComida.fromJson(Map<String, dynamic> j) => RegistroComida(
        EstadoComida.values.firstWhere(
          (e) => e.name == j['estado'],
          orElse: () => EstadoComida.no,
        ),
        j['nota'] as String? ?? '',
      );
}

class ConfigNutricion {
  final String nombrePlan;
  final List<int> diasLibres; // 1 = lunes ... 7 = domingo

  const ConfigNutricion({
    this.nombrePlan = 'Mi plan',
    this.diasLibres = const [7],
  });

  ConfigNutricion copyWith({String? nombrePlan, List<int>? diasLibres}) =>
      ConfigNutricion(
        nombrePlan: nombrePlan ?? this.nombrePlan,
        diasLibres: diasLibres ?? this.diasLibres,
      );

  Map<String, dynamic> toJson() => {
        'nombrePlan': nombrePlan,
        'diasLibres': diasLibres,
      };

  factory ConfigNutricion.fromJson(Map<String, dynamic> j) => ConfigNutricion(
        nombrePlan: j['nombrePlan'] as String? ?? 'Mi plan',
        diasLibres:
            (j['diasLibres'] as List?)?.map((e) => e as int).toList() ??
                const [7],
      );
}