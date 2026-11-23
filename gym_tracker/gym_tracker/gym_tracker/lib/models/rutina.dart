/// Grupos cuyos ejercicios se miden con cronómetro (sin peso ni repeticiones).
const List<String> gruposCronometro = [
  'Cardio',
  'Calentamiento',
  'Estiramiento',
];

class Ejercicio {
  final String id;
  final String nombre;
  final String grupo; // músculo principal, o tipo (cardio, calentamiento...)
  final String equipo;
  final bool unilateral; // se registra el lado izquierdo y el derecho
  final List<String> secundarios;

  const Ejercicio({
    required this.id,
    required this.nombre,
    required this.grupo,
    this.equipo = '',
    this.unilateral = false,
    this.secundarios = const [],
  });

  /// Cardio, calentamiento y estiramiento se miden con cronómetro.
  bool get usaCronometro => gruposCronometro.contains(grupo);

  /// "Pierna", "Brazo" o vacío, según el músculo que trabaja.
  String get miembro {
    switch (grupo) {
      case 'Cuádriceps':
      case 'Isquiotibiales':
      case 'Gemelos':
      case 'Glúteo':
        return 'Pierna';
      case 'Bíceps':
      case 'Tríceps':
      case 'Antebrazo':
      case 'Hombro':
      case 'Pecho':
      case 'Espalda':
        return 'Brazo';
      default:
        return '';
    }
  }

  /// Nombre del lado: "Pierna izq.", "Brazo der." o "Izquierda"/"Derecha".
  String etiquetaLado(String? lado) {
    if (lado == null) return '';
    final izquierdo = lado == 'izq';
    if (miembro.isEmpty) return izquierdo ? 'Izquierda' : 'Derecha';
    return '$miembro ${izquierdo ? 'izq.' : 'der.'}';
  }

  String get musculos => secundarios.isEmpty
      ? grupo
      : '$grupo · Secundario: ${secundarios.join(', ')}';

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'grupo': grupo,
        'equipo': equipo,
        'unilateral': unilateral,
        'secundarios': secundarios,
      };

  factory Ejercicio.fromJson(Map<String, dynamic> j) => Ejercicio(
        id: j['id'] as String,
        nombre: j['nombre'] as String,
        grupo: j['grupo'] as String,
        equipo: j['equipo'] as String? ?? '',
        unilateral: j['unilateral'] as bool? ?? false,
        secundarios: (j['secundarios'] as List?)
                ?.map((e) => e as String)
                .toList() ??
            const [],
      );
}

class Rutina {
  final String id;
  final String nombre;
  final List<Ejercicio> ejercicios;

  Rutina({
    required this.id,
    required this.nombre,
    required this.ejercicios,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'ejercicios': ejercicios.map((e) => e.toJson()).toList(),
      };

  factory Rutina.fromJson(Map<String, dynamic> j) => Rutina(
        id: j['id'] as String,
        nombre: j['nombre'] as String,
        ejercicios: (j['ejercicios'] as List)
            .map((e) => Ejercicio.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}