import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';
import 'services/almacen.dart';
import 'services/notificaciones.dart';
import 'services/sesion_controller.dart';
import 'theme/app_theme.dart';
import 'utils/unidades.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Unidad de peso elegida (kg o lb) antes de dibujar la primera pantalla
  final ajustes = await Almacen().cargarAjustes();
  Unidades.usaLibras.value = ajustes.usarLibras;

  // Si Android cerró la app en pleno entrenamiento, se recupera la sesión
  await SesionController.instancia.restaurar();

  runApp(const GymApp());
  Notificaciones.instancia.iniciar().then((_) async {
    await Notificaciones.instancia.reprogramarRecordatorios();
    await Notificaciones.instancia.reprogramarRecordatoriosAgua();
    await Notificaciones.instancia.reprogramarRecordatoriosComidas();
  });
}

class GymApp extends StatelessWidget {
  const GymApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Workout Tracker',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.oscuro,
      home: const SplashScreen(),
    );
  }
}