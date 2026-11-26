import 'package:flutter/material.dart';
import '../models/ajustes.dart';
import '../services/almacen.dart';
import '../services/habitos_almacen.dart';
import '../services/notificaciones.dart';
import '../utils/habitos.dart';
import '../utils/unidades.dart';

String _formatoHora(int hora, int minuto) =>
    '${hora.toString().padLeft(2, '0')}:${minuto.toString().padLeft(2, '0')}';

class AjustesScreen extends StatefulWidget {
  const AjustesScreen({super.key});

  @override
  State<AjustesScreen> createState() => _AjustesScreenState();
}

class _AjustesScreenState extends State<AjustesScreen> {
  final _almacen = Almacen();
  Ajustes? _ajustes;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final a = await _almacen.cargarAjustes();
    if (!mounted) return;
    setState(() => _ajustes = a);
  }

  Future<void> _cambiar(Ajustes nuevos) async {
    setState(() => _ajustes = nuevos);
    Unidades.usaLibras.value = nuevos.usarLibras;
    await _almacen.guardarAjustes(nuevos);
    // La pestaña Hábitos recarga las metas
    AlmacenHabitos.cambios.value++;
    await Notificaciones.instancia.reprogramarRecordatorios();
    await Notificaciones.instancia.reprogramarRecordatoriosAgua();
  }

  Future<void> _elegirHora(Ajustes a) async {
    final elegida = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: a.hora, minute: a.minuto),
    );
    if (elegida == null || !mounted) return;
    await _cambiar(a.copyWith(hora: elegida.hour, minuto: elegida.minute));
  }

  Future<void> _probar() async {
    final ok = await Notificaciones.instancia.mostrarPrueba();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Notificación enviada'
              : 'Activa las notificaciones de la app en los ajustes del celular',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = _ajustes;
    final primario = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: a == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                const _Encabezado('Unidades de peso'),
                ListTile(
                  title: const Text('Kilogramos (kg)'),
                  trailing:
                      !a.usarLibras ? Icon(Icons.check, color: primario) : null,
                  onTap: () => _cambiar(a.copyWith(usarLibras: false)),
                ),
                ListTile(
                  title: const Text('Libras (lb)'),
                  trailing:
                      a.usarLibras ? Icon(Icons.check, color: primario) : null,
                  onTap: () => _cambiar(a.copyWith(usarLibras: true)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    'Tus pesos se guardan en kilos y se convierten automáticamente.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                const Divider(),
                const _Encabezado('Hábitos'),
                ListTile(
                  title: const Text('Meta de agua al día'),
                  trailing: DropdownButton<int>(
                    value: a.metaAguaMl,
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final ml in const [1500, 2000, 2500, 3000, 3500, 4000])
                        DropdownMenuItem(
                          value: ml,
                          child: Text('${litrosTexto(ml)} L'),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) _cambiar(a.copyWith(metaAguaMl: v));
                    },
                  ),
                ),
                ListTile(
                  title: const Text('Meta de sueño'),
                  trailing: DropdownButton<int>(
                    value: a.metaSuenoMin,
                    underline: const SizedBox.shrink(),
                    items: [
                      for (int m = 360; m <= 600; m += 30)
                        DropdownMenuItem(value: m, child: Text(horasMinTexto(m))),
                    ],
                    onChanged: (v) {
                      if (v != null) _cambiar(a.copyWith(metaSuenoMin: v));
                    },
                  ),
                ),
                SwitchListTile(
                  title: const Text('Recordatorios de agua'),
                  subtitle: const Text(
                    'Se detienen por hoy cuando cumples tu meta',
                  ),
                  value: a.recordatorioAgua,
                  onChanged: (v) => _cambiar(a.copyWith(recordatorioAgua: v)),
                ),
                if (a.recordatorioAgua) ...[
                  ListTile(
                    title: const Text('Cada'),
                    trailing: DropdownButton<int>(
                      value: a.aguaCadaHoras,
                      underline: const SizedBox.shrink(),
                      items: [
                        for (final h in const [1, 2, 3, 4])
                          DropdownMenuItem(
                            value: h,
                            child: Text(h == 1 ? '1 hora' : '$h horas'),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) _cambiar(a.copyWith(aguaCadaHoras: v));
                      },
                    ),
                  ),
                  ListTile(
                    title: const Text('Desde'),
                    trailing: DropdownButton<int>(
                      value: a.aguaDesde,
                      underline: const SizedBox.shrink(),
                      items: [
                        for (int h = 5; h <= 12; h++)
                          DropdownMenuItem(
                            value: h,
                            child: Text(horaTexto(h * 60)),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) _cambiar(a.copyWith(aguaDesde: v));
                      },
                    ),
                  ),
                  ListTile(
                    title: const Text('Hasta'),
                    trailing: DropdownButton<int>(
                      value: a.aguaHasta,
                      underline: const SizedBox.shrink(),
                      items: [
                        for (int h = 16; h <= 23; h++)
                          DropdownMenuItem(
                            value: h,
                            child: Text(horaTexto(h * 60)),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) _cambiar(a.copyWith(aguaHasta: v));
                      },
                    ),
                  ),
                ],
                const Divider(),
                const _Encabezado('Recordatorio de inactividad'),
                SwitchListTile(
                  title: const Text('Avisarme si llevo días sin entrenar'),
                  subtitle: const Text('Una notificación para retomar tu rutina'),
                  value: a.recordatorioActivo,
                  onChanged: (v) => _cambiar(a.copyWith(recordatorioActivo: v)),
                ),
                if (a.recordatorioActivo) ...[
                  ListTile(
                    title: const Text('Avisar después de'),
                    trailing: DropdownButton<int>(
                      value: a.diasSinEntrenar,
                      underline: const SizedBox.shrink(),
                      items: [
                        for (int d = 1; d <= 14; d++)
                          DropdownMenuItem(
                            value: d,
                            child: Text(d == 1 ? '1 día' : '$d días'),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) _cambiar(a.copyWith(diasSinEntrenar: v));
                      },
                    ),
                  ),
                  ListTile(
                    title: const Text('Hora del aviso'),
                    trailing: Text(
                      _formatoHora(a.hora, a.minuto),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    onTap: () => _elegirHora(a),
                  ),
                ],
                const Divider(),
                const _Encabezado('Entrenamiento abierto'),
                SwitchListTile(
                  title: const Text('Avisarme si dejo un entrenamiento sin actividad'),
                  subtitle: const Text('Por si olvidas terminarlo o descartarlo'),
                  value: a.avisoSesionAbierta,
                  onChanged: (v) => _cambiar(a.copyWith(avisoSesionAbierta: v)),
                ),
                if (a.avisoSesionAbierta)
                  ListTile(
                    title: const Text('Avisar después de'),
                    trailing: DropdownButton<int>(
                      value: a.minutosSesionAbierta,
                      underline: const SizedBox.shrink(),
                      items: [
                        for (final m in const [5, 15, 30, 45, 60, 90])
                          DropdownMenuItem(value: m, child: Text('$m min')),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          _cambiar(a.copyWith(minutosSesionAbierta: v));
                        }
                      },
                    ),
                  ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Enviar notificación de prueba'),
                  onTap: _probar,
                ),
              ],
            ),
    );
  }
}

class _Encabezado extends StatelessWidget {
  final String texto;

  const _Encabezado(this.texto);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        texto,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }
}