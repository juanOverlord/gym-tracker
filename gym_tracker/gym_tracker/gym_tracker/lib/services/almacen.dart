import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ajustes.dart';
import '../models/rutina.dart';
import '../models/sesion.dart';

class Almacen {
  static const _claveRutinas = 'rutinas';
  static const _claveEjerciciosPropios = 'ejercicios_propios';
  static const _claveSesiones = 'sesiones';
  static const _claveAjustes = 'ajustes';

  static final ValueNotifier<int> cambiosRutinas = ValueNotifier<int>(0);
  static final ValueNotifier<int> cambiosSesiones = ValueNotifier<int>(0);

  static const List<String> grupos = [
    'Pecho',
    'Espalda',
    'Hombro',
    'Bíceps',
    'Tríceps',
    'Antebrazo',
    'Cuádriceps',
    'Isquiotibiales',
    'Gemelos',
    'Glúteo',
    'Core',
    'Cardio',
    'Calentamiento',
    'Estiramiento',
  ];

  /// Ejercicios del catálogo que se hacen de un lado a la vez.
  static const Set<int> _unilaterales = {
    33, 54, 57, 60, 71, 78, 79, 81, 99, 101, 105, 115, 117, 154, 156, 157, 158,
  };

  static Ejercicio _e(
    int n,
    String nombre,
    String grupo,
    String equipo, [
    List<String> secundarios = const [],
  ]) =>
      Ejercicio(
        id: 'base_$n',
        nombre: nombre,
        grupo: grupo,
        equipo: equipo,
        unilateral: _unilaterales.contains(n),
        secundarios: secundarios,
      );

  static final List<Ejercicio> catalogoBase = [
    // ---- Pecho ----
    _e(1, 'Press de banca', 'Pecho', 'Barra', ['Tríceps', 'Hombro']),
    _e(2, 'Press inclinado con mancuernas', 'Pecho', 'Mancuernas', ['Hombro', 'Tríceps']),
    _e(3, 'Aperturas con mancuernas', 'Pecho', 'Mancuernas', ['Hombro']),
    _e(25, 'Press inclinado con barra', 'Pecho', 'Barra', ['Hombro', 'Tríceps']),
    _e(26, 'Press declinado con barra', 'Pecho', 'Barra', ['Tríceps']),
    _e(27, 'Press de banca con mancuernas', 'Pecho', 'Mancuernas', ['Tríceps', 'Hombro']),
    _e(28, 'Press de pecho en máquina', 'Pecho', 'Máquina', ['Tríceps', 'Hombro']),
    _e(29, 'Cruces en polea', 'Pecho', 'Polea', ['Hombro']),
    _e(30, 'Aperturas en máquina (Pec deck)', 'Pecho', 'Máquina'),
    _e(31, 'Flexiones', 'Pecho', 'Peso corporal', ['Tríceps', 'Hombro', 'Core']),
    _e(32, 'Pullover con mancuerna', 'Pecho', 'Mancuerna', ['Espalda', 'Tríceps']),

    // ---- Espalda ----
    _e(4, 'Dominadas', 'Espalda', 'Barra fija', ['Bíceps', 'Core']),
    _e(5, 'Remo con barra', 'Espalda', 'Barra', ['Bíceps', 'Hombro']),
    _e(6, 'Jalón al pecho', 'Espalda', 'Polea', ['Bíceps']),
    _e(33, 'Remo con mancuerna', 'Espalda', 'Mancuerna', ['Bíceps', 'Hombro']),
    _e(34, 'Remo en polea baja', 'Espalda', 'Polea', ['Bíceps']),
    _e(35, 'Remo sentado en máquina', 'Espalda', 'Máquina', ['Bíceps']),
    _e(36, 'Remo en T', 'Espalda', 'Barra T', ['Bíceps', 'Hombro']),
    _e(37, 'Jalón al pecho agarre cerrado', 'Espalda', 'Polea', ['Bíceps']),
    _e(38, 'Pullover en polea', 'Espalda', 'Polea', ['Tríceps']),
    _e(39, 'Peso muerto convencional', 'Espalda', 'Barra', ['Isquiotibiales', 'Glúteo', 'Core']),
    _e(40, 'Hiperextensiones', 'Espalda', 'Banco romano', ['Glúteo', 'Isquiotibiales']),
    _e(41, 'Encogimientos con mancuernas', 'Espalda', 'Mancuernas', ['Hombro', 'Antebrazo']),

    // ---- Hombro ----
    _e(7, 'Press militar', 'Hombro', 'Barra', ['Tríceps']),
    _e(8, 'Elevaciones laterales', 'Hombro', 'Mancuernas'),
    _e(42, 'Press de hombro con mancuernas', 'Hombro', 'Mancuernas', ['Tríceps']),
    _e(43, 'Press Arnold', 'Hombro', 'Mancuernas', ['Tríceps']),
    _e(44, 'Elevaciones frontales', 'Hombro', 'Mancuernas', ['Pecho']),
    _e(45, 'Elevaciones posteriores (pájaros)', 'Hombro', 'Mancuernas', ['Espalda']),
    _e(46, 'Face pull', 'Hombro', 'Polea', ['Espalda']),
    _e(47, 'Elevaciones laterales en polea', 'Hombro', 'Polea'),
    _e(48, 'Press de hombro en máquina', 'Hombro', 'Máquina', ['Tríceps']),
    _e(49, 'Remo al mentón', 'Hombro', 'Barra', ['Espalda', 'Bíceps']),

    // ---- Bíceps ----
    _e(9, 'Curl de bíceps con barra', 'Bíceps', 'Barra'),
    _e(50, 'Curl de bíceps con barra Z', 'Bíceps', 'Barra Z'),
    _e(51, 'Curl alternado con mancuernas', 'Bíceps', 'Mancuernas'),
    _e(52, 'Curl simultáneo con mancuernas', 'Bíceps', 'Mancuernas'),
    _e(10, 'Curl martillo', 'Bíceps', 'Mancuernas', ['Antebrazo']),
    _e(53, 'Curl martillo cruzado', 'Bíceps', 'Mancuernas', ['Antebrazo']),
    _e(54, 'Curl concentrado', 'Bíceps', 'Mancuerna'),
    _e(55, 'Curl inclinado con mancuernas', 'Bíceps', 'Mancuernas'),
    _e(56, 'Curl predicador', 'Bíceps', 'Banco Scott'),
    _e(57, 'Curl predicador con mancuerna', 'Bíceps', 'Mancuerna'),
    _e(58, 'Curl en polea baja', 'Bíceps', 'Polea'),
    _e(59, 'Curl en polea alta', 'Bíceps', 'Poleas'),
    _e(60, 'Curl unilateral en polea', 'Bíceps', 'Polea'),
    _e(61, 'Curl en banco Scott con barra Z', 'Bíceps', 'Barra Z'),
    _e(62, 'Curl araña (Spider Curl)', 'Bíceps', 'Banco y barra'),
    _e(63, 'Curl de bíceps en máquina', 'Bíceps', 'Máquina'),
    _e(64, 'Curl de bíceps con banda elástica', 'Bíceps', 'Banda'),
    _e(65, 'Dominadas supinas (Chin-ups)', 'Bíceps', 'Barra fija', ['Espalda']),
    _e(66, 'Curl Zottman', 'Bíceps', 'Mancuernas', ['Antebrazo']),
    _e(67, 'Curl de arrastre (Drag Curl)', 'Bíceps', 'Barra'),

    // ---- Tríceps ----
    _e(11, 'Extensión de tríceps en polea', 'Tríceps', 'Polea'),
    _e(68, 'Extensión de tríceps con cuerda', 'Tríceps', 'Polea'),
    _e(69, 'Extensión de tríceps con barra recta', 'Tríceps', 'Polea'),
    _e(70, 'Extensión de tríceps con barra V', 'Tríceps', 'Polea'),
    _e(71, 'Extensión de tríceps unilateral', 'Tríceps', 'Polea'),
    _e(72, 'Extensión de tríceps por encima de la cabeza', 'Tríceps', 'Mancuerna'),
    _e(73, 'Extensión francesa con barra Z', 'Tríceps', 'Barra Z'),
    _e(74, 'Extensión francesa con mancuernas', 'Tríceps', 'Mancuernas'),
    _e(75, 'Press francés acostado (Skull Crusher)', 'Tríceps', 'Barra Z'),
    _e(76, 'Press de banca con agarre cerrado', 'Tríceps', 'Barra', ['Pecho', 'Hombro']),
    _e(12, 'Fondos en paralelas', 'Tríceps', 'Peso corporal', ['Pecho', 'Hombro']),
    _e(77, 'Fondos en banco', 'Tríceps', 'Banco', ['Hombro', 'Pecho']),
    _e(78, 'Patada de tríceps', 'Tríceps', 'Mancuerna'),
    _e(79, 'Patada de tríceps en polea', 'Tríceps', 'Polea'),
    _e(80, 'Extensión de tríceps en máquina', 'Tríceps', 'Máquina'),
    _e(81, 'Extensión unilateral por encima de la cabeza', 'Tríceps', 'Mancuerna'),
    _e(82, 'Flexiones con agarre cerrado', 'Tríceps', 'Peso corporal', ['Pecho', 'Hombro']),
    _e(83, 'Extensión de tríceps con banda', 'Tríceps', 'Banda'),
    _e(84, 'Press JM', 'Tríceps', 'Barra', ['Pecho']),
    _e(85, 'Extensión de tríceps en polea por encima de la cabeza', 'Tríceps', 'Polea'),

    // ---- Antebrazo ----
    _e(86, 'Curl de muñeca con barra', 'Antebrazo', 'Barra'),
    _e(87, 'Curl de muñeca con mancuernas', 'Antebrazo', 'Mancuernas'),
    _e(88, 'Curl de muñeca inverso con barra', 'Antebrazo', 'Barra'),
    _e(89, 'Curl de muñeca inverso con mancuernas', 'Antebrazo', 'Mancuernas'),
    _e(90, 'Curl inverso con barra', 'Antebrazo', 'Barra', ['Bíceps']),
    _e(91, 'Curl inverso con barra Z', 'Antebrazo', 'Barra Z', ['Bíceps']),
    _e(92, "Farmer's Walk", 'Antebrazo', 'Mancuernas', ['Core', 'Hombro']),
    _e(93, 'Sostén de discos (Plate Pinch)', 'Antebrazo', 'Discos'),
    _e(94, 'Colgarse de la barra (Dead Hang)', 'Antebrazo', 'Barra fija', ['Hombro', 'Espalda']),
    _e(95, 'Rodillo de muñeca (Wrist Roller)', 'Antebrazo', 'Rodillo'),
    _e(96, 'Curl de dedos con barra', 'Antebrazo', 'Barra'),
    _e(97, 'Extensión de muñeca con banda', 'Antebrazo', 'Banda elástica'),

    // ---- Cuádriceps ----
    _e(13, 'Sentadilla', 'Cuádriceps', 'Barra', ['Glúteo', 'Core']),
    _e(15, 'Prensa de pierna', 'Cuádriceps', 'Máquina', ['Glúteo']),
    _e(98, 'Sentadilla frontal', 'Cuádriceps', 'Barra', ['Glúteo', 'Core']),
    _e(99, 'Sentadilla búlgara', 'Cuádriceps', 'Mancuernas', ['Glúteo']),
    _e(100, 'Extensión de cuádriceps', 'Cuádriceps', 'Máquina'),
    _e(101, 'Zancada con mancuerna', 'Cuádriceps', 'Mancuernas', ['Glúteo', 'Isquiotibiales']),
    _e(156, 'Zancada fija', 'Cuádriceps', 'Peso corporal / mancuernas', ['Glúteo', 'Isquiotibiales']),
    _e(157, 'Zancada en Smith', 'Cuádriceps', 'Máquina Smith', ['Glúteo', 'Isquiotibiales']),
    _e(158, 'Zancada en máquina hack', 'Cuádriceps', 'Máquina hack', ['Glúteo', 'Isquiotibiales']),
    _e(102, 'Sentadilla hack', 'Cuádriceps', 'Máquina', ['Glúteo']),
    _e(103, 'Sentadilla goblet', 'Cuádriceps', 'Mancuerna', ['Glúteo', 'Core']),
    _e(104, 'Sentadilla en máquina Smith', 'Cuádriceps', 'Máquina Smith', ['Glúteo']),
    _e(105, 'Subidas al cajón (Step-up)', 'Cuádriceps', 'Cajón y mancuernas', ['Glúteo']),

    // ---- Isquiotibiales ----
    _e(14, 'Peso muerto rumano', 'Isquiotibiales', 'Barra', ['Glúteo', 'Espalda']),
    _e(106, 'Curl femoral acostado', 'Isquiotibiales', 'Máquina', ['Gemelos']),
    _e(107, 'Curl femoral sentado', 'Isquiotibiales', 'Máquina', ['Gemelos']),
    _e(108, 'Peso muerto con piernas rígidas', 'Isquiotibiales', 'Barra', ['Glúteo', 'Espalda']),
    _e(109, 'Buenos días', 'Isquiotibiales', 'Barra', ['Glúteo', 'Espalda']),
    _e(110, 'Curl nórdico', 'Isquiotibiales', 'Peso corporal', ['Gemelos', 'Glúteo']),
    _e(111, 'Peso muerto rumano con mancuernas', 'Isquiotibiales', 'Mancuernas', ['Glúteo', 'Espalda']),

    // ---- Gemelos ----
    _e(112, 'Elevación de talones de pie', 'Gemelos', 'Máquina'),
    _e(113, 'Elevación de talones sentado', 'Gemelos', 'Máquina'),
    _e(114, 'Elevación de talones en prensa', 'Gemelos', 'Máquina'),
    _e(115, 'Elevación de talones a una pierna', 'Gemelos', 'Peso corporal'),

    // ---- Glúteo ----
    _e(16, 'Hip thrust con barra', 'Glúteo', 'Barra', ['Isquiotibiales']),
    _e(153, 'Hip thrust en máquina Smith', 'Glúteo', 'Máquina Smith', ['Isquiotibiales']),
    _e(154, 'Hip thrust unilateral con mancuerna', 'Glúteo', 'Mancuerna', ['Isquiotibiales']),
    _e(155, 'Hip thrust con mancuerna', 'Glúteo', 'Mancuerna', ['Isquiotibiales']),
    _e(116, 'Puente de glúteo', 'Glúteo', 'Peso corporal', ['Isquiotibiales']),
    _e(117, 'Patada de glúteo en polea', 'Glúteo', 'Polea', ['Isquiotibiales']),
    _e(118, 'Abducción de cadera en máquina', 'Glúteo', 'Máquina'),
    _e(119, 'Sentadilla sumo', 'Glúteo', 'Mancuerna', ['Cuádriceps', 'Isquiotibiales']),

    // ---- Core ----
    _e(17, 'Plancha', 'Core', 'Peso corporal', ['Hombro']),
    _e(120, 'Crunch abdominal', 'Core', 'Peso corporal'),
    _e(121, 'Elevación de piernas colgado', 'Core', 'Barra fija', ['Antebrazo']),
    _e(122, 'Crunch en polea', 'Core', 'Polea'),
    _e(123, 'Rueda abdominal (Ab wheel)', 'Core', 'Rueda', ['Hombro']),
    _e(124, 'Plancha lateral', 'Core', 'Peso corporal'),
    _e(125, 'Giros rusos (Russian twist)', 'Core', 'Peso corporal'),
    _e(126, 'Bicicleta abdominal', 'Core', 'Peso corporal'),

    // ---- Cardio (con cronómetro) ----
    _e(18, 'Caminadora', 'Cardio', 'Máquina'),
    _e(19, 'Bicicleta estática', 'Cardio', 'Máquina'),
    _e(20, 'Elíptica', 'Cardio', 'Máquina'),
    _e(21, 'Correr al aire libre', 'Cardio', 'Exterior'),
    _e(22, 'Escaladora', 'Cardio', 'Máquina'),
    _e(23, 'Remo en máquina', 'Cardio', 'Máquina'),
    _e(24, 'Cuerda para saltar', 'Cardio', 'Cuerda'),
    _e(127, 'Caminata al aire libre', 'Cardio', 'Exterior'),
    _e(128, 'Natación', 'Cardio', 'Alberca'),
    _e(129, 'Ciclismo al aire libre', 'Cardio', 'Exterior'),

    // ---- Calentamiento (con cronómetro) ----
    _e(130, 'Calentamiento general', 'Calentamiento', ''),
    _e(131, 'Movilidad de hombros', 'Calentamiento', 'Peso corporal'),
    _e(132, 'Círculos de brazos', 'Calentamiento', 'Peso corporal'),
    _e(133, 'Rotaciones de cadera', 'Calentamiento', 'Peso corporal'),
    _e(134, 'Movilidad de columna (gato-camello)', 'Calentamiento', 'Peso corporal'),
    _e(135, 'Jumping jacks', 'Calentamiento', 'Peso corporal'),
    _e(136, 'Caminata ligera', 'Calentamiento', 'Máquina'),
    _e(137, 'Sentadillas al aire', 'Calentamiento', 'Peso corporal'),
    _e(138, 'Rotaciones de muñecas y tobillos', 'Calentamiento', 'Peso corporal'),
    _e(139, 'Calentamiento con banda elástica', 'Calentamiento', 'Banda'),

    // ---- Estiramiento (con cronómetro) ----
    _e(140, 'Estiramiento general', 'Estiramiento', ''),
    _e(141, 'Estiramiento de isquiotibiales', 'Estiramiento', 'Peso corporal'),
    _e(142, 'Estiramiento de cuádriceps', 'Estiramiento', 'Peso corporal'),
    _e(143, 'Estiramiento de pectoral en pared', 'Estiramiento', 'Peso corporal'),
    _e(144, 'Estiramiento de hombro cruzado', 'Estiramiento', 'Peso corporal'),
    _e(145, 'Estiramiento de tríceps por encima de la cabeza', 'Estiramiento', 'Peso corporal'),
    _e(146, 'Estiramiento de espalda baja (rodillas al pecho)', 'Estiramiento', 'Peso corporal'),
    _e(147, 'Estiramiento de gemelos en pared', 'Estiramiento', 'Peso corporal'),
    _e(148, 'Postura del niño', 'Estiramiento', 'Peso corporal'),
    _e(149, 'Estiramiento de flexores de cadera', 'Estiramiento', 'Peso corporal'),
    _e(150, 'Estiramiento de glúteo (figura 4)', 'Estiramiento', 'Peso corporal'),
    _e(151, 'Estiramiento de antebrazo y muñecas', 'Estiramiento', 'Peso corporal'),
    _e(152, 'Estiramiento de cuello', 'Estiramiento', 'Peso corporal'),
  ];

  static final Map<String, Ejercicio> _catalogoPorId = {
    for (final e in catalogoBase) e.id: e,
  };

  /// Pone un ejercicio al día con el catálogo actual:
  /// - Los del catálogo base reciben su versión vigente (grupo, secundarios,
  ///   equipo, si es unilateral).
  /// - Los propios creados cuando "Pierna" era un solo grupo pasan a "Cuádriceps".
  static Ejercicio actualizado(Ejercicio e) {
    final base = _catalogoPorId[e.id];
    if (base != null) return base;

    if (e.grupo == 'Pierna' || e.secundarios.contains('Pierna')) {
      final grupo = e.grupo == 'Pierna' ? 'Cuádriceps' : e.grupo;
      final secundarios = <String>{
        for (final s in e.secundarios) s == 'Pierna' ? 'Cuádriceps' : s,
      }..remove(grupo);
      return Ejercicio(
        id: e.id,
        nombre: e.nombre,
        grupo: grupo,
        equipo: e.equipo,
        unilateral: e.unilateral,
        secundarios: secundarios.toList(),
      );
    }
    return e;
  }

  Future<List<Rutina>> cargarRutinas() async {
    final prefs = await SharedPreferences.getInstance();
    final texto = prefs.getString(_claveRutinas);
    if (texto == null) return [];
    final lista = jsonDecode(texto) as List;
    return lista.map((e) {
      final r = Rutina.fromJson(e as Map<String, dynamic>);
      return Rutina(
        id: r.id,
        nombre: r.nombre,
        ejercicios: r.ejercicios.map(actualizado).toList(),
      );
    }).toList();
  }

  Future<void> guardarRutinas(List<Rutina> rutinas) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _claveRutinas,
      jsonEncode(rutinas.map((r) => r.toJson()).toList()),
    );
    cambiosRutinas.value++;
  }

  Future<List<Ejercicio>> cargarEjerciciosPropios() async {
    final prefs = await SharedPreferences.getInstance();
    final texto = prefs.getString(_claveEjerciciosPropios);
    if (texto == null) return [];
    final lista = jsonDecode(texto) as List;
    return lista
        .map((e) => actualizado(Ejercicio.fromJson(e as Map<String, dynamic>)))
        .toList();
  }

  Future<void> guardarEjerciciosPropios(List<Ejercicio> ejercicios) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _claveEjerciciosPropios,
      jsonEncode(ejercicios.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<Sesion>> cargarSesiones() async {
    final prefs = await SharedPreferences.getInstance();
    final texto = prefs.getString(_claveSesiones);
    if (texto == null) return [];
    final lista = jsonDecode(texto) as List;
    return lista.map((e) {
      final s = Sesion.fromJson(e as Map<String, dynamic>);
      return Sesion(
        id: s.id,
        rutinaNombre: s.rutinaNombre,
        inicio: s.inicio,
        duracionSegundos: s.duracionSegundos,
        ejercicios: s.ejercicios
            .map((x) => EjercicioSesion(
                  ejercicio: actualizado(x.ejercicio),
                  series: x.series,
                  nota: x.nota,
                  descansoSegundos: x.descansoSegundos,
                  descansoPorLado: x.descansoPorLado,
                ))
            .toList(),
      );
    }).toList();
  }

  Future<void> guardarSesiones(List<Sesion> sesiones) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _claveSesiones,
      jsonEncode(sesiones.map((s) => s.toJson()).toList()),
    );
    cambiosSesiones.value++;
  }

  Future<Ajustes> cargarAjustes() async {
    final prefs = await SharedPreferences.getInstance();
    final texto = prefs.getString(_claveAjustes);
    if (texto == null) return const Ajustes();
    try {
      return Ajustes.fromJson(jsonDecode(texto) as Map<String, dynamic>);
    } catch (_) {
      return const Ajustes();
    }
  }

  Future<void> guardarAjustes(Ajustes ajustes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_claveAjustes, jsonEncode(ajustes.toJson()));
  }
}