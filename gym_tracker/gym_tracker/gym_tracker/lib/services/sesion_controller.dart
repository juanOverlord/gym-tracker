import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ajustes.dart';
import '../models/rutina.dart';
import '../models/sesion.dart';
import 'almacen.dart';
import 'notificaciones.dart';

class SesionController extends ChangeNotifier with WidgetsBindingObserver {
  SesionController._();
  static final SesionController instancia = SesionController._();

  static const _claveSnapshot = 'sesion_en_curso';

  final Almacen _almacen = Almacen();

  Rutina? rutina;
  DateTime? inicio;
  Duration transcurrido = Duration.zero;
  List<EjercicioSesion> ejercicios = [];
  Map<String, EjercicioSesion> anteriores = {};
  List<Sesion> _historial = [];
  Ajustes _ajustes = const Ajustes();

  int? descansoIndice;
  int descansoRestante = 0;
  int descansoTotal = 0;
  DateTime? _descansoFin;

  DateTime? _ultimoAvisoAgendado;

  /// true si la sesión se recuperó al abrir la app (el inicio lo avisa una vez).
  bool recuperada = false;

  Timer? _timer;
  Timer? _guardadoPendiente;
  bool _observando = false;
  bool _iniciando = false;

  bool get activa => rutina != null;

  int get seriesTotales =>
      ejercicios.fold(0, (suma, e) => suma + e.series.length);

  int get seriesCompletadas => ejercicios.fold(
      0, (suma, e) => suma + e.series.where((s) => s.completada).length);

  bool get hayCronometroCorriendo =>
      ejercicios.any((e) => e.series.any((s) => s.corriendoDesde != null));

  EjercicioSesion? _buscarPrevio(String ejercicioId) {
    for (final s in _historial.reversed) {
      for (final x in s.ejercicios) {
        if (x.ejercicio.id == ejercicioId) return x;
      }
    }
    return null;
  }

  EjercicioSesion _nuevoEjercicioSesion(Ejercicio e) {
    final previo = _buscarPrevio(e.id);
    if (previo != null) anteriores[e.id] = previo;

    final List<Serie> series;
    if (e.usaCronometro) {
      // Una sola serie y sin descanso; el usuario agrega más si quiere
      series = [Serie()];
    } else if (e.unilateral) {
      // Siempre en pares: izquierda y derecha, la misma cantidad por lado
      series = [
        for (int i = 0; i < 3; i++) ...[
          Serie(lado: 'izq'),
          Serie(lado: 'der'),
        ],
      ];
    } else {
      series = List.generate(3, (_) => Serie());
    }

    return EjercicioSesion(
      ejercicio: e,
      series: series,
      descansoSegundos: e.usaCronometro ? 0 : (previo?.descansoSegundos ?? 90),
      descansoPorLado: previo?.descansoPorLado ?? false,
    );
  }

  Future<void> iniciar(Rutina r) async {
    if (activa || _iniciando) return;
    _iniciando = true;

    _historial = await _almacen.cargarSesiones();
    _ajustes = await _almacen.cargarAjustes();

    anteriores = {};
    rutina = r;
    inicio = DateTime.now();
    transcurrido = Duration.zero;
    _detenerDescanso();
    ejercicios = r.ejercicios.map(_nuevoEjercicioSesion).toList();

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    _iniciando = false;
    _observar(true);
    _ultimoAvisoAgendado = null;
    registrarActividad();
    notifyListeners();
  }

  // ------------------------------------------------- guardado y recuperación

  /// Escucha el ciclo de vida de la app para guardar al instante cuando pasa
  /// a segundo plano (justo antes de que Android pueda cerrarla).
  void _observar(bool activar) {
    if (activar && !_observando) {
      WidgetsBinding.instance.addObserver(this);
      _observando = true;
    } else if (!activar && _observando) {
      WidgetsBinding.instance.removeObserver(this);
      _observando = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!activa) return;
    if (state != AppLifecycleState.resumed) {
      _guardadoPendiente?.cancel();
      _guardadoPendiente = null;
      _escribirSnapshot();
    }
  }

  /// Guarda la sesión como máximo 2 segundos después de un cambio.
  void _programarGuardado() {
    _guardadoPendiente ??= Timer(const Duration(seconds: 2), () {
      _guardadoPendiente = null;
      _escribirSnapshot();
    });
  }

  Future<void> _escribirSnapshot() async {
    if (!activa) return;
    try {
      Map<String, dynamic>? cronometro;
      final ejerciciosJson = <Map<String, dynamic>>[];
      for (int i = 0; i < ejercicios.length; i++) {
        final e = ejercicios[i];
        final json = e.toJson();
        final seriesJson = json['series'] as List;
        for (int j = 0; j < e.series.length; j++) {
          final s = e.series[j];
          final desde = s.corriendoDesde;
          if (desde != null) {
            // Se guarda lo acumulado y el momento en que arrancó el cronómetro
            (seriesJson[j] as Map<String, dynamic>)['segundos'] = s.segundos;
            cronometro = {'e': i, 's': j, 'desde': desde.toIso8601String()};
          }
        }
        ejerciciosJson.add(json);
      }

      Map<String, dynamic>? descanso;
      if (descansoIndice != null && _descansoFin != null) {
        descanso = {
          'indice': descansoIndice,
          'fin': _descansoFin!.toIso8601String(),
          'total': descansoTotal,
        };
      }

      final mapa = <String, dynamic>{
        'guardado': DateTime.now().toIso8601String(),
        'rutina': rutina!.toJson(),
        'inicio': inicio!.toIso8601String(),
        'ejercicios': ejerciciosJson,
        'cronometro': cronometro,
        'descanso': descanso,
      };

      final prefs = await SharedPreferences.getInstance();
      if (!activa) return; // se terminó mientras se preparaba el guardado
      await prefs.setString(_claveSnapshot, jsonEncode(mapa));
    } catch (_) {}
  }

  Future<void> _borrarSnapshot() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_claveSnapshot);
    } catch (_) {}
  }

  /// Si Android cerró la app en pleno entrenamiento, vuelve a armar la sesión.
  /// Se llama una vez al abrir la app.
  Future<void> restaurar() async {
    if (activa) return;
    final prefs = await SharedPreferences.getInstance();
    final texto = prefs.getString(_claveSnapshot);
    if (texto == null) return;

    try {
      final j = jsonDecode(texto) as Map<String, dynamic>;
      final r = Rutina.fromJson(j['rutina'] as Map<String, dynamic>);
      final guardados = (j['ejercicios'] as List)
          .map((e) => EjercicioSesion.fromJson(e as Map<String, dynamic>))
          .toList();

      // Pone cada ejercicio al día con el catálogo actual
      final lista = guardados
          .map((x) => EjercicioSesion(
                ejercicio: Almacen.actualizado(x.ejercicio),
                series: x.series,
                nota: x.nota,
                descansoSegundos: x.descansoSegundos,
                descansoPorLado: x.descansoPorLado,
              ))
          .toList();

      _historial = await _almacen.cargarSesiones();
      _ajustes = await _almacen.cargarAjustes();

      anteriores = {};
      for (final e in lista) {
        final previo = _buscarPrevio(e.ejercicio.id);
        if (previo != null) anteriores[e.ejercicio.id] = previo;
      }

      // Cronómetro que estaba corriendo: sigue contando desde que arrancó
      final cro = j['cronometro'] as Map<String, dynamic>?;
      if (cro != null) {
        final i = cro['e'] as int;
        final s = cro['s'] as int;
        if (i < lista.length && s < lista[i].series.length) {
          lista[i].series[s].corriendoDesde =
              DateTime.parse(cro['desde'] as String);
        }
      }

      rutina = r;
      inicio = DateTime.parse(j['inicio'] as String);
      ejercicios = lista;
      transcurrido = DateTime.now().difference(inicio!);

      // Descanso que todavía no terminaba
      final des = j['descanso'] as Map<String, dynamic>?;
      if (des != null) {
        final fin = DateTime.parse(des['fin'] as String);
        final indice = des['indice'] as int;
        if (fin.isAfter(DateTime.now()) && indice < ejercicios.length) {
          descansoIndice = indice;
          _descansoFin = fin;
          descansoTotal = des['total'] as int;
          descansoRestante =
              (fin.difference(DateTime.now()).inMilliseconds / 1000).ceil();
        }
      }

      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
      _observar(true);
      recuperada = true;
      _ultimoAvisoAgendado = null;
      registrarActividad();
      if (descansoIndice != null) _notificarDescanso();
      notifyListeners();
    } catch (_) {
      // Si los datos están dañados, se descartan para no trabar la app
      rutina = null;
      inicio = null;
      ejercicios = [];
      await prefs.remove(_claveSnapshot);
    }
  }

  // ------------------------------------------------------------ actividad

  /// Marca que el usuario hizo algo en la sesión: programa el guardado y
  /// reprograma el aviso de inactividad (como mucho una vez cada 45 segundos).
  void registrarActividad() {
    if (!activa) return;
    _programarGuardado();

    final ahora = DateTime.now();
    final ultimo = _ultimoAvisoAgendado;
    if (ultimo != null &&
        ahora.difference(ultimo) < const Duration(seconds: 45)) {
      return;
    }
    _ultimoAvisoAgendado = ahora;

    if (_ajustes.avisoSesionAbierta) {
      Notificaciones.instancia
          .programarAvisoSesionAbierta(minutos: _ajustes.minutosSesionAbierta);
    } else {
      Notificaciones.instancia.cancelarAvisoSesionAbierta();
    }
  }

  void _tick() {
    final ahora = DateTime.now();
    transcurrido = ahora.difference(inicio!);

    // Un cronómetro en marcha cuenta como actividad (evita el aviso de inactividad)
    if (hayCronometroCorriendo) registrarActividad();

    if (descansoIndice != null && _descansoFin != null) {
      final msRestantes = _descansoFin!.difference(ahora).inMilliseconds;
      if (msRestantes <= 0) {
        // El aviso del sistema se encarga; si no se pudo programar, avisamos aquí.
        _detenerDescanso(cancelarNotificaciones: false);
        if (!Notificaciones.instancia.finProgramado) _alertar();
        Notificaciones.instancia.finProgramado = false;
      } else {
        descansoRestante = (msRestantes / 1000).ceil();
      }
    }
    notifyListeners();
  }

  Future<void> _alertar() async {
    try {
      await HapticFeedback.vibrate();
      await SystemSound.play(SystemSoundType.alert);
    } catch (_) {}
  }

  void _detenerDescanso({bool cancelarNotificaciones = true}) {
    descansoIndice = null;
    descansoRestante = 0;
    descansoTotal = 0;
    _descansoFin = null;
    if (cancelarNotificaciones) {
      Notificaciones.instancia.cancelarDescanso();
    }
  }

  void _notificarDescanso() {
    if (descansoIndice == null || _descansoFin == null) return;
    final restante = _descansoFin!.difference(DateTime.now());
    if (restante.isNegative) return;
    Notificaciones.instancia.iniciarDescanso(
      ejercicio: ejercicios[descansoIndice!].ejercicio.nombre,
      duracion: restante,
    );
  }

  /// En un ejercicio unilateral, indica si el otro lado de la serie ya está completo.
  bool _parCompleto(EjercicioSesion e, Serie serie) {
    final i = e.series.indexOf(serie);
    if (i < 0) return true;
    final pareja = i.isEven ? i + 1 : i - 1;
    if (pareja < 0 || pareja >= e.series.length) return true;
    return e.series[pareja].completada;
  }

  void cambiarSerieCompletada(
    int indiceEjercicio,
    Serie serie,
    bool completada,
  ) {
    registrarActividad();
    final e = ejercicios[indiceEjercicio];

    if (completada) {
      var descansar = e.descansoSegundos > 0;
      // Unilateral sin descanso entre lados: se descansa solo cuando los dos
      // lados de la serie están completos.
      if (descansar && e.ejercicio.unilateral && !e.descansoPorLado) {
        descansar = _parCompleto(e, serie);
      }
      if (descansar) {
        descansoIndice = indiceEjercicio;
        descansoRestante = e.descansoSegundos;
        descansoTotal = e.descansoSegundos;
        _descansoFin =
            DateTime.now().add(Duration(seconds: e.descansoSegundos));
        _notificarDescanso();
      }
    } else if (descansoIndice == indiceEjercicio) {
      _detenerDescanso();
    }
    notifyListeners();
  }

  void omitirDescanso() {
    registrarActividad();
    _detenerDescanso();
    notifyListeners();
  }

  void agregarTiempoDescanso(int segundos) {
    registrarActividad();
    if (_descansoFin == null) return;
    _descansoFin = _descansoFin!.add(Duration(seconds: segundos));
    descansoTotal += segundos;
    descansoRestante += segundos;
    _notificarDescanso();
    notifyListeners();
  }

  void cambiarDescanso(int indiceEjercicio, int segundos) {
    registrarActividad();
    ejercicios[indiceEjercicio].descansoSegundos = segundos;
    notifyListeners();
  }

  void cambiarDescansoPorLado(int indiceEjercicio, bool valor) {
    registrarActividad();
    ejercicios[indiceEjercicio].descansoPorLado = valor;
    notifyListeners();
  }

  /// Inicia o pausa el cronómetro de una serie de cardio, calentamiento o
  /// estiramiento. Solo puede haber uno corriendo a la vez.
  void alternarCronometro(Serie serie) {
    registrarActividad();
    if (serie.corriendoDesde != null) {
      serie.pausar();
    } else {
      for (final e in ejercicios) {
        for (final s in e.series) {
          s.pausar();
        }
      }
      serie.iniciar();
    }
    notifyListeners();
  }

  void establecerSegundos(Serie serie, int segundos) {
    registrarActividad();
    serie.pausar();
    serie.segundos = segundos < 0 ? 0 : segundos;
    notifyListeners();
  }

  void agregarSerie(int indiceEjercicio) {
    registrarActividad();
    final e = ejercicios[indiceEjercicio];

    if (e.ejercicio.unilateral && !e.ejercicio.usaCronometro) {
      // Se agrega siempre un par: un lado izquierdo y uno derecho,
      // con los valores del par anterior.
      final n = e.series.length;
      final ultimaIzq = n >= 2 ? e.series[n - 2] : null;
      final ultimaDer = n >= 1 ? e.series[n - 1] : null;
      e.series.add(Serie(
        lado: 'izq',
        peso: ultimaIzq?.peso ?? 0,
        reps: ultimaIzq?.reps ?? 0,
      ));
      e.series.add(Serie(
        lado: 'der',
        peso: ultimaDer?.peso ?? 0,
        reps: ultimaDer?.reps ?? 0,
      ));
    } else {
      final nueva = Serie();
      // La serie nueva arranca con los valores de la última (solo con peso)
      if (!e.ejercicio.usaCronometro && e.series.isNotEmpty) {
        nueva.peso = e.series.last.peso;
        nueva.reps = e.series.last.reps;
      }
      e.series.add(nueva);
    }
    notifyListeners();
  }

  /// Copia los valores de la primera serie a las demás que aún no se han tocado.
  /// Una serie se considera "sin tocar" si está en 0 o si todavía tiene el
  /// valor que tenía la primera antes de este cambio.
  void propagarPrimeraSerie(
    int indiceEjercicio, {
    required double pesoAnterior,
    required int repsAnterior,
  }) {
    final e = ejercicios[indiceEjercicio];
    if (e.ejercicio.usaCronometro || e.series.length < 2) return;
    final primera = e.series.first;

    for (int j = 1; j < e.series.length; j++) {
      final s = e.series[j];
      if (s.completada) continue;
      if (s.peso == 0 || s.peso == pesoAnterior) s.peso = primera.peso;
      if (s.reps == 0 || s.reps == repsAnterior) s.reps = primera.reps;
    }
    notifyListeners();
  }

  void eliminarSerie(int indiceEjercicio, int indiceSerie) {
    registrarActividad();
    final e = ejercicios[indiceEjercicio];

    if (e.ejercicio.unilateral &&
        !e.ejercicio.usaCronometro &&
        e.series.length >= 2) {
      // En unilaterales se quita el par completo (izquierda y derecha)
      final inicioPar = (indiceSerie ~/ 2) * 2;
      final finPar =
          inicioPar + 2 > e.series.length ? e.series.length : inicioPar + 2;
      e.series.removeRange(inicioPar, finPar);
    } else {
      e.series.removeAt(indiceSerie);
    }
    notifyListeners();
  }

  /// Agrega un ejercicio solo a la sesión en curso (no cambia la rutina guardada).
  void agregarEjercicio(Ejercicio e) {
    registrarActividad();
    ejercicios.add(_nuevoEjercicioSesion(e));
    notifyListeners();
  }

  /// Sube (delta = -1) o baja (delta = 1) un ejercicio dentro de la sesión.
  void moverEjercicio(int indice, int delta) {
    final nuevo = indice + delta;
    if (nuevo < 0 || nuevo >= ejercicios.length) return;
    registrarActividad();
    final e = ejercicios.removeAt(indice);
    ejercicios.insert(nuevo, e);

    // Mantener bien ubicado el descanso en curso
    if (descansoIndice == indice) {
      descansoIndice = nuevo;
    } else if (descansoIndice == nuevo) {
      descansoIndice = indice;
    }
    notifyListeners();
  }

  /// Quita un ejercicio de la sesión en curso (no cambia la rutina guardada).
  void eliminarEjercicio(int indice) {
    if (indice < 0 || indice >= ejercicios.length) return;
    registrarActividad();
    ejercicios.removeAt(indice);

    // Mantener bien ubicado el descanso en curso
    if (descansoIndice != null) {
      if (descansoIndice == indice) {
        _detenerDescanso();
      } else if (descansoIndice! > indice) {
        descansoIndice = descansoIndice! - 1;
      }
    }
    notifyListeners();
  }

  /// Guarda la sesión y la cierra. Devuelve la sesión guardada,
  /// o null si no había series completadas.
  Future<Sesion?> terminar() async {
    // Detener cronómetros en marcha para guardar el tiempo exacto
    for (final e in ejercicios) {
      for (final s in e.series) {
        s.pausar();
      }
    }

    final aGuardar = ejercicios
        .map((e) => EjercicioSesion(
              ejercicio: e.ejercicio,
              series: e.series.where((s) => s.completada).toList(),
              nota: e.nota,
              descansoSegundos: e.descansoSegundos,
              descansoPorLado: e.descansoPorLado,
            ))
        .where((e) => e.series.isNotEmpty)
        .toList();

    Sesion? guardada;
    if (aGuardar.isNotEmpty) {
      final sesiones = await _almacen.cargarSesiones();
      guardada = Sesion(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        rutinaNombre: rutina!.nombre,
        inicio: inicio!,
        duracionSegundos: DateTime.now().difference(inicio!).inSeconds,
        ejercicios: aGuardar,
      );
      sesiones.add(guardada);
      await _almacen.guardarSesiones(sesiones);
    }
    _limpiar();

    if (guardada != null) {
      // Con un entrenamiento nuevo, los recordatorios cuentan desde hoy.
      Notificaciones.instancia.reprogramarRecordatorios();
    }
    return guardada;
  }

  void descartar() => _limpiar();

  void _limpiar() {
    _timer?.cancel();
    _timer = null;
    _guardadoPendiente?.cancel();
    _guardadoPendiente = null;
    _observar(false);
    rutina = null;
    inicio = null;
    transcurrido = Duration.zero;
    ejercicios = [];
    anteriores = {};
    _historial = [];
    _ultimoAvisoAgendado = null;
    recuperada = false;
    _detenerDescanso();
    Notificaciones.instancia.cancelarAvisoSesionAbierta();
    // La sesión terminó o se descartó: ya no hay nada que recuperar
    _borrarSnapshot();
    notifyListeners();
  }
}