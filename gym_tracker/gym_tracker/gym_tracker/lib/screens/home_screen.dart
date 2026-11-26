import 'package:flutter/material.dart';
import '../services/sesion_controller.dart';
import '../utils/formato.dart';
import 'ajustes_screen.dart';
import 'entrenar_screen.dart';
import 'habitos_screen.dart';
import 'historial_screen.dart';
import 'nutricion_screen.dart';
import 'sesion_activa_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _indice = 0;

  final _paginas = const [
    EntrenarScreen(),
    NutricionScreen(),
    HabitosScreen(),
    HistorialScreen(),
  ];

  @override
  void initState() {
    super.initState();
    // Si la app se abrió recuperando un entrenamiento en curso, se avisa una vez
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctrl = SesionController.instancia;
      if (ctrl.recuperada && mounted) {
        ctrl.recuperada = false;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Recuperamos tu entrenamiento en curso'),
            duration: const Duration(seconds: 8),
            action: SnackBarAction(
              label: 'Continuar',
              onPressed: () => abrirSesionActiva(context),
            ),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.fitness_center),
            SizedBox(width: 10),
            Text(
              'Workout Tracker',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Ajustes',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AjustesScreen()),
            ),
          ),
        ],
      ),
      body: _paginas[_indice],
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _BannerSesion(),
          NavigationBar(
            selectedIndex: _indice,
            onDestinationSelected: (i) => setState(() => _indice = i),
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.fitness_center), label: 'Entrenar'),
              NavigationDestination(
                  icon: Icon(Icons.restaurant_menu), label: 'Nutrición'),
              NavigationDestination(
                  icon: Icon(Icons.water_drop), label: 'Hábitos'),
              NavigationDestination(
                  icon: Icon(Icons.show_chart), label: 'Historial'),
            ],
          ),
        ],
      ),
    );
  }
}

class _BannerSesion extends StatelessWidget {
  const _BannerSesion();

  @override
  Widget build(BuildContext context) {
    final ctrl = SesionController.instancia;
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        if (!ctrl.activa) return const SizedBox.shrink();
        final colores = Theme.of(context).colorScheme;
        final estilo = TextStyle(color: colores.onPrimaryContainer);
        return Material(
          color: colores.primaryContainer,
          child: InkWell(
            onTap: () => abrirSesionActiva(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Icon(Icons.fitness_center,
                      size: 20, color: colores.onPrimaryContainer),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${ctrl.rutina!.nombre} · en curso',
                      style: estilo,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    formatoTiempo(ctrl.transcurrido),
                    style: estilo.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.chevron_right, color: colores.onPrimaryContainer),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}