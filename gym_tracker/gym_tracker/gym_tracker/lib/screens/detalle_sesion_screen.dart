import 'package:flutter/material.dart';
import '../models/sesion.dart';
import '../services/almacen.dart';
import '../services/notificaciones.dart';
import '../utils/formato.dart';
import '../utils/unidades.dart';
import 'progreso_ejercicio_screen.dart';

class DetalleSesionScreen extends StatelessWidget {
  final Sesion sesion;

  const DetalleSesionScreen({super.key, required this.sesion});

  Future<void> _eliminar(BuildContext context) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Eliminar entrenamiento?'),
        content: const Text(
          'Se borrará de tu historial y ya no contará para tu racha.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;

    final almacen = Almacen();
    final sesiones = await almacen.cargarSesiones();
    sesiones.removeWhere((s) => s.id == sesion.id);
    await almacen.guardarSesiones(sesiones);
    // El último entrenamiento pudo cambiar: recalcula los recordatorios
    Notificaciones.instancia.reprogramarRecordatorios();

    if (context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final series =
        sesion.ejercicios.fold<int>(0, (a, e) => a + e.series.length);
    final volumen = sesion.ejercicios.fold<double>(
      0,
      (a, e) => a + e.series.fold<double>(0, (b, s) => b + s.peso * s.reps),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(sesion.rutinaNombre),
        actions: [
          IconButton(
            tooltip: 'Eliminar',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _eliminar(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mayuscula(fechaCompleta(sesion.inicio)),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    horaCorta(sesion.inicio),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _Estadistica(
                          titulo: 'Duración',
                          valor: formatoTiempo(
                              Duration(seconds: sesion.duracionSegundos)),
                        ),
                      ),
                      Expanded(
                        child: _Estadistica(
                          titulo: 'Ejercicios',
                          valor: '${sesion.ejercicios.length}',
                        ),
                      ),
                      Expanded(
                        child: _Estadistica(
                          titulo: 'Series',
                          valor: '$series',
                        ),
                      ),
                      if (volumen > 0)
                        Expanded(
                          child: _Estadistica(
                            titulo: 'Volumen',
                            valor: Unidades.texto(volumen),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          for (final e in sesion.ejercicios)
            _TarjetaEjercicioHistorial(ejercicio: e),
        ],
      ),
    );
  }
}

class _Estadistica extends StatelessWidget {
  final String titulo;
  final String valor;

  const _Estadistica({required this.titulo, required this.valor});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(valor, style: Theme.of(context).textTheme.titleLarge),
        ),
        const SizedBox(height: 2),
        Text(titulo, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _TarjetaEjercicioHistorial extends StatelessWidget {
  final EjercicioSesion ejercicio;

  const _TarjetaEjercicioHistorial({required this.ejercicio});

  @override
  Widget build(BuildContext context) {
    final conCronometro = ejercicio.ejercicio.usaCronometro;
    final nota = ejercicio.nota.trim();
    final conLado = ejercicio.series.any((s) => s.lado != null);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                ProgresoEjercicioScreen(ejercicio: ejercicio.ejercicio),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ejercicio.ejercicio.nombre,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          ejercicio.ejercicio.musculos,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.show_chart,
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                ],
              ),
              if (nota.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.edit_note,
                        size: 18,
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(child: Text(nota)),
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              for (int j = 0; j < ejercicio.series.length; j++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      SizedBox(
                        width: conLado ? 92 : 36,
                        child: Text(
                          ejercicio.series[j].lado != null
                              ? ejercicio.ejercicio
                                  .etiquetaLado(ejercicio.series[j].lado)
                              : '${j + 1}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      Text(
                        conCronometro
                            ? (ejercicio.series[j].segundos > 0
                                ? formatoTiempo(Duration(
                                    seconds: ejercicio.series[j].segundos))
                                : 'Completada')
                            : (ejercicio.series[j].peso == 0
                                ? '${ejercicio.series[j].reps} reps'
                                : '${Unidades.texto(ejercicio.series[j].peso)} × ${ejercicio.series[j].reps}'),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}