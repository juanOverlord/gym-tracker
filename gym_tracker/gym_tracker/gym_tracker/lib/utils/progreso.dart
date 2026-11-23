import 'dart:math';
import '../models/rutina.dart';
import '../models/sesion.dart';

/// Lo que hiciste en un ejercicio durante un entrenamiento.
class RegistroEjercicio {
  final DateTime fecha;
  final String rutina;
  final List<Serie> series;

  const RegistroEjercicio({
    required this.fecha,
    required this.rutina,
    required this.series,
  });

  double get pesoMax => series.fold<double>(0, (a, s) => max(a, s.peso));

  double get volumen =>
      series.fold<double>(0, (a, s) => a + s.peso * s.reps);

  /// Estimación de 1RM con la fórmula de Epley.
  double get unRmEstimado => series.fold<double>(
        0,
        (a, s) => max(a, s.reps <= 1 ? s.peso : s.peso * (1 + s.reps / 30)),
      );

  int get repsMax => series.fold<int>(0, (a, s) => max(a, s.reps));

  int get repsTotal => series.fold<int>(0, (a, s) => a + s.reps);

  int get segundos => series.fold<int>(0, (a, s) => a + s.segundos);
}

/// Registros de un ejercicio, del más antiguo al más reciente.
List<RegistroEjercicio> registrosDe(List<Sesion> sesiones, String ejercicioId) {
  final lista = <RegistroEjercicio>[];
  for (final s in sesiones) {
    for (final e in s.ejercicios) {
      if (e.ejercicio.id == ejercicioId) {
        lista.add(RegistroEjercicio(
          fecha: s.inicio,
          rutina: s.rutinaNombre,
          series: e.series,
        ));
      }
    }
  }
  lista.sort((a, b) => a.fecha.compareTo(b.fecha));
  return lista;
}

class ResumenEjercicio {
  final Ejercicio ejercicio;
  final int entrenamientos;
  final double mejorPeso;
  final int mejorSegundos;
  final int mejorReps;
  final DateTime ultima;

  const ResumenEjercicio({
    required this.ejercicio,
    required this.entrenamientos,
    required this.mejorPeso,
    required this.mejorSegundos,
    required this.mejorReps,
    required this.ultima,
  });
}

/// Un resumen por cada ejercicio que has hecho, el más reciente primero.
List<ResumenEjercicio> resumenesEjercicios(List<Sesion> sesiones) {
  final porId = <String, List<RegistroEjercicio>>{};
  final ejercicios = <String, Ejercicio>{};
  final ordenadas = [...sesiones]..sort((a, b) => a.inicio.compareTo(b.inicio));

  for (final s in ordenadas) {
    for (final e in s.ejercicios) {
      ejercicios[e.ejercicio.id] = e.ejercicio;
      porId.putIfAbsent(e.ejercicio.id, () => []).add(
            RegistroEjercicio(
              fecha: s.inicio,
              rutina: s.rutinaNombre,
              series: e.series,
            ),
          );
    }
  }

  final lista = <ResumenEjercicio>[];
  porId.forEach((id, registros) {
    lista.add(ResumenEjercicio(
      ejercicio: ejercicios[id]!,
      entrenamientos: registros.length,
      mejorPeso: registros.fold<double>(0, (a, r) => max(a, r.pesoMax)),
      mejorSegundos: registros.fold<int>(0, (a, r) => max(a, r.segundos)),
      mejorReps: registros.fold<int>(0, (a, r) => max(a, r.repsMax)),
      ultima: registros.last.fecha,
    ));
  });
  lista.sort((a, b) => b.ultima.compareTo(a.ultima));
  return lista;
}