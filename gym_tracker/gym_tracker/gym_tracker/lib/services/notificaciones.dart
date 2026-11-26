import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'almacen.dart';
import '../models/habito.dart';
import 'habitos_almacen.dart';
import '../utils/habitos.dart';
import 'nutricion_almacen.dart';

class Notificaciones {
  Notificaciones._();
  static final Notificaciones instancia = Notificaciones._();

  static const int _idCuenta = 1;
  static const int _idFin = 2;
  static const String _icono = 'ic_stat_timer';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _iniciado = false;

  /// true si las notificaciones están permitidas.
  bool habilitado = false;

  /// true si el aviso de fin de descanso quedó programado en el sistema.
  bool finProgramado = false;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  Future<void> iniciar() async {
    if (_iniciado) return;
    try {
      tz_data.initializeTimeZones();
      await _plugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings(_icono),
        ),
      );
      _iniciado = true;
      debugPrint('Notificaciones: plugin inicializado');
      final concedido = await _android?.requestNotificationsPermission();
      debugPrint('Notificaciones: permiso solicitado -> $concedido');
    } catch (e) {
      debugPrint('Notificaciones: error al iniciar -> $e');
    }
  }

  Future<bool> _permitido() async {
    try {
      return await _android?.areNotificationsEnabled() ?? false;
    } catch (e) {
      debugPrint('Notificaciones: error al revisar permiso -> $e');
      return false;
    }
  }

  /// Muestra la cuenta regresiva y programa el aviso de fin.
  /// Si ya había un descanso, lo reemplaza (sirve también para el +10 s).
  Future<void> iniciarDescanso({
    required String ejercicio,
    required Duration duracion,
  }) async {
    finProgramado = false;
    if (!_iniciado) await iniciar();
    if (!_iniciado) {
      debugPrint('Notificaciones: sigue sin inicializarse, se omite');
      return;
    }

    habilitado = await _permitido();
    debugPrint('Notificaciones: permitidas=$habilitado');
    if (!habilitado) return;

    try {
      final fin = DateTime.now().add(duracion);
      await _plugin.cancel(_idFin);
      await _plugin.show(
        _idCuenta,
        'Descanso · $ejercicio',
        'Termina cuando el contador llegue a cero',
        NotificationDetails(
          android: AndroidNotificationDetails(
            'descanso_cuenta_v2',
            'Cuenta regresiva del descanso',
            channelDescription: 'Muestra el tiempo que falta de descanso',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            ongoing: true,
            autoCancel: false,
            onlyAlertOnce: true,
            playSound: false,
            enableVibration: false,
            showWhen: true,
            when: fin.millisecondsSinceEpoch,
            usesChronometer: true,
            chronometerCountDown: true,
            timeoutAfter: duracion.inMilliseconds,
            visibility: NotificationVisibility.public,
            icon: _icono,
          ),
        ),
      );
      debugPrint('Notificaciones: cuenta mostrada (${duracion.inSeconds}s)');
    } catch (e) {
      debugPrint('Notificaciones: error al mostrar la cuenta -> $e');
    }

    try {
      await _programarFin(duracion);
      finProgramado = true;
      debugPrint('Notificaciones: aviso de fin programado');
    } catch (e) {
      finProgramado = false;
      debugPrint('Notificaciones: error al programar el fin -> $e');
    }
  }

  Future<void> _programarFin(Duration duracion) async {
    final fecha = tz.TZDateTime.now(tz.UTC).add(duracion);
    const detalles = NotificationDetails(
      android: AndroidNotificationDetails(
        'descanso_fin',
        'Fin del descanso',
        channelDescription: 'Aviso cuando termina el descanso entre series',
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        visibility: NotificationVisibility.public,
        icon: _icono,
      ),
    );

    try {
      await _plugin.zonedSchedule(
        _idFin,
        '¡Descanso terminado!',
        'Es hora de la siguiente serie',
        fecha,
        detalles,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('Notificaciones: alarma exacta no disponible ($e), uso aproximada');
      await _plugin.zonedSchedule(
        _idFin,
        '¡Descanso terminado!',
        'Es hora de la siguiente serie',
        fecha,
        detalles,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  /// Quita la cuenta regresiva y cancela el aviso de fin.
  Future<void> cancelarDescanso() async {
    finProgramado = false;
    if (!_iniciado) return;
    try {
      await _plugin.cancel(_idCuenta);
      await _plugin.cancel(_idFin);
    } catch (e) {
      debugPrint('Notificaciones: error al cancelar -> $e');
    }
  }

    static const List<int> _idsRecordatorio = [10, 11, 12];
  static const int _idSesionAbierta = 3;
  static const int _idPrueba = 99;

  NotificationDetails get _detallesRecordatorio => const NotificationDetails(
        android: AndroidNotificationDetails(
          'recordatorio_entreno',
          'Recordatorios de entrenamiento',
          channelDescription: 'Te avisa cuando llevas varios días sin entrenar',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          visibility: NotificationVisibility.public,
          icon: _icono,
        ),
      );

  NotificationDetails get _detallesSesionAbierta => const NotificationDetails(
        android: AndroidNotificationDetails(
          'sesion_abierta',
          'Entrenamiento sin actividad',
          channelDescription:
              'Avisa si dejas un entrenamiento abierto sin actividad',
          importance: Importance.high,
          priority: Priority.high,
          visibility: NotificationVisibility.public,
          icon: _icono,
        ),
      );

  Future<void> _programar({
    required int id,
    required String titulo,
    required String cuerpo,
    required DateTime momento,
    required NotificationDetails detalles,
  }) {
    return _plugin.zonedSchedule(
      id,
      titulo,
      cuerpo,
      tz.TZDateTime.from(momento, tz.UTC),
      detalles,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  /// Cancela y vuelve a programar los recordatorios de "días sin entrenar".
  /// Se llama al abrir la app, al guardar un entrenamiento y al cambiar ajustes.
  Future<void> reprogramarRecordatorios() async {
    if (!_iniciado) await iniciar();
    if (!_iniciado) return;
    try {
      for (final id in _idsRecordatorio) {
        await _plugin.cancel(id);
      }

      final almacen = Almacen();
      final ajustes = await almacen.cargarAjustes();
      if (!ajustes.recordatorioActivo) return;

      final sesiones = await almacen.cargarSesiones();
      if (sesiones.isEmpty) return;
      if (!await _permitido()) return;

      final ultimo = sesiones
          .map((s) => s.inicio)
          .reduce((a, b) => a.isAfter(b) ? a : b);
      final ahora = DateTime.now();

      for (int k = 0; k < _idsRecordatorio.length; k++) {
        final dias = ajustes.diasSinEntrenar + 2 * k;
        final momento = DateTime(
          ultimo.year,
          ultimo.month,
          ultimo.day + dias,
          ajustes.hora,
          ajustes.minuto,
        );
        if (!momento.isAfter(ahora)) continue;

        final texto = dias == 1 ? '1 día' : '$dias días';
        await _programar(
          id: _idsRecordatorio[k],
          titulo: '¡Es hora de entrenar!',
          cuerpo: 'Llevas $texto sin entrenar. Tu próxima sesión te espera.',
          momento: momento,
          detalles: _detallesRecordatorio,
        );
        debugPrint('Notificaciones: recordatorio programado para $momento');
      }
    } catch (e) {
      debugPrint('Notificaciones: error al programar recordatorios -> $e');
    }
  }

  /// Programa (o reprograma) el aviso de sesión abierta sin actividad.
  Future<void> programarAvisoSesionAbierta({required int minutos}) async {
    if (!_iniciado) return;
    try {
      if (!await _permitido()) return;
      await _programar(
        id: _idSesionAbierta,
        titulo: '¿Sigues entrenando?',
        cuerpo:
            'Llevas $minutos minutos sin registrar nada. Si ya terminaste, guarda o descarta tu entrenamiento.',
        momento: DateTime.now().add(Duration(minutes: minutos)),
        detalles: _detallesSesionAbierta,
      );
    } catch (e) {
      debugPrint('Notificaciones: error al programar aviso de sesión -> $e');
    }
  }

  Future<void> cancelarAvisoSesionAbierta() async {
    if (!_iniciado) return;
    try {
      await _plugin.cancel(_idSesionAbierta);
    } catch (e) {
      debugPrint('Notificaciones: error al cancelar aviso de sesión -> $e');
    }
  }

  /// Muestra una notificación al instante. Devuelve false si no hay permiso.
  Future<bool> mostrarPrueba() async {
    if (!_iniciado) await iniciar();
    if (!_iniciado) return false;
    try {
      habilitado = await _permitido();
      if (!habilitado) {
        await _android?.requestNotificationsPermission();
        return false;
      }
      await _plugin.show(
        _idPrueba,
        'Notificación de prueba',
        'Si ves esto, los avisos funcionan.',
        _detallesRecordatorio,
      );
      return true;
    } catch (e) {
      debugPrint('Notificaciones: error en la prueba -> $e');
      return false;
    }
  }
    static const int _baseAgua = 200;
  static const int _maxAgua = 40;

  NotificationDetails get _detallesAgua => const NotificationDetails(
        android: AndroidNotificationDetails(
          'recordatorio_agua',
          'Recordatorios de agua',
          channelDescription: 'Te recuerda tomar agua durante el día',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          visibility: NotificationVisibility.public,
          icon: _icono,
        ),
      );

  /// Programa los recordatorios de agua que faltan hoy y los de mañana.
  /// Si ya cumpliste tu meta de hoy, no programa los de hoy.
  Future<void> reprogramarRecordatoriosAgua() async {
    if (!_iniciado) await iniciar();
    if (!_iniciado) return;
    try {
      for (int i = 0; i < _maxAgua; i++) {
        await _plugin.cancel(_baseAgua + i);
      }

      final ajustes = await Almacen().cargarAjustes();
      if (!ajustes.recordatorioAgua) return;
      if (!await _permitido()) return;

      final ahora = DateTime.now();
      final registros = await AlmacenHabitos().cargarRegistros();
      final aguaHoy = registros[claveFecha(ahora)]?.aguaMl ?? 0;
      final metaCumplida = aguaHoy >= ajustes.metaAguaMl;
      final paso = ajustes.aguaCadaHoras < 1 ? 1 : ajustes.aguaCadaHoras;

      var n = 0;
      for (int dia = 0; dia < 2; dia++) {
        if (dia == 0 && metaCumplida) continue;
        for (int h = ajustes.aguaDesde; h <= ajustes.aguaHasta; h += paso) {
          if (n >= _maxAgua) break;
          final momento = DateTime(ahora.year, ahora.month, ahora.day + dia, h);
          if (!momento.isAfter(ahora)) continue;
          await _programar(
            id: _baseAgua + n,
            titulo: 'Hora de tomar agua',
            cuerpo: 'Un vaso ahora te acerca a tu meta del día.',
            momento: momento,
            detalles: _detallesAgua,
          );
          n++;
        }
      }
    } catch (e) {
      debugPrint('Notificaciones: error al programar recordatorios de agua -> $e');
    }
  }
    static const int _baseComidas = 300;
  static const int _maxComidas = 100;

  NotificationDetails get _detallesComida => const NotificationDetails(
        android: AndroidNotificationDetails(
          'recordatorio_comida',
          'Recordatorios de comidas',
          channelDescription: 'Te recuerda tus comidas y colaciones',
          importance: Importance.high,
          priority: Priority.high,
          visibility: NotificationVisibility.public,
          icon: _icono,
        ),
      );

  /// Programa los avisos de comidas de los próximos 14 días.
  /// Se vuelve a llamar al abrir la app y al cambiar el menú o registrar algo.
  Future<void> reprogramarRecordatoriosComidas() async {
    if (!_iniciado) await iniciar();
    if (!_iniciado) return;
    try {
      for (int i = 0; i < _maxComidas; i++) {
        await _plugin.cancel(_baseComidas + i);
      }
      if (!await _permitido()) return;

      final almacen = AlmacenNutricion();
      final comidas =
          (await almacen.cargarComidas()).where((c) => c.recordar).toList();
      if (comidas.isEmpty) return;
      final config = await almacen.cargarConfig();
      final registros = await almacen.cargarRegistros();

      final ahora = DateTime.now();
      var n = 0;
      for (int d = 0; d < 14; d++) {
        final fecha = DateTime(ahora.year, ahora.month, ahora.day + d);
        if (config.diasLibres.contains(fecha.weekday)) continue;

        final delDia = comidas.where((c) => c.aplicaEn(fecha)).toList()
          ..sort((a, b) => a.horaMin.compareTo(b.horaMin));

        for (final c in delDia) {
          if (n >= _maxComidas) break;
          // Si ya registraste esa comida hoy, no hace falta avisar
          if (d == 0 && registros[claveFecha(fecha)]?[c.id] != null) continue;

          final minutos = c.horaMin - c.antesMin < 0 ? 0 : c.horaMin - c.antesMin;
          final momento = DateTime(
            fecha.year,
            fecha.month,
            fecha.day,
            minutos ~/ 60,
            minutos % 60,
          );
          if (!momento.isAfter(ahora)) continue;

          final descripcion = c.descripcion.trim();
          await _programar(
            id: _baseComidas + n,
            titulo: '${c.nombre} · ${horaTexto(c.horaMin)}',
            cuerpo: descripcion.isEmpty
                ? 'Es hora de tu ${c.nombre.toLowerCase()}.'
                : descripcion.split('\n').first,
            momento: momento,
            detalles: _detallesComida,
          );
          n++;
        }
      }
    } catch (e) {
      debugPrint('Notificaciones: error al programar avisos de comidas -> $e');
    }
  }
}