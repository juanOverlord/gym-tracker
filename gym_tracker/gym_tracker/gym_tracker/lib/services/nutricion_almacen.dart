import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/nutricion.dart';

/// Guarda el menú, lo registrado en cada día y la configuración del plan.
class AlmacenNutricion {
  static const _claveComidas = 'nutricion_comidas';
  static const _claveRegistros = 'nutricion_registros';
  static const _claveConfig = 'nutricion_config';

  /// Sube cada vez que cambia algo de Nutrición.
  static final ValueNotifier<int> cambios = ValueNotifier<int>(0);

  Future<List<Comida>> cargarComidas() async {
    final prefs = await SharedPreferences.getInstance();
    final texto = prefs.getString(_claveComidas);
    if (texto == null) return [];
    final lista = jsonDecode(texto) as List;
    return lista
        .map((e) => Comida.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> guardarComidas(List<Comida> comidas) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _claveComidas,
      jsonEncode(comidas.map((c) => c.toJson()).toList()),
    );
    cambios.value++;
  }

  /// Fecha -> (id de la comida -> registro).
  Future<Map<String, Map<String, RegistroComida>>> cargarRegistros() async {
    final prefs = await SharedPreferences.getInstance();
    final texto = prefs.getString(_claveRegistros);
    if (texto == null) return {};
    final mapa = jsonDecode(texto) as Map<String, dynamic>;
    return mapa.map(
      (clave, dia) => MapEntry(
        clave,
        (dia as Map<String, dynamic>).map(
          (id, r) => MapEntry(
            id,
            RegistroComida.fromJson(r as Map<String, dynamic>),
          ),
        ),
      ),
    );
  }

  /// Guarda el registro de una comida. Con null se quita.
  Future<void> guardarRegistro(
    String clave,
    String comidaId,
    RegistroComida? registro,
  ) async {
    final todos = await cargarRegistros();
    final dia = todos.putIfAbsent(clave, () => {});
    if (registro == null) {
      dia.remove(comidaId);
      if (dia.isEmpty) todos.remove(clave);
    } else {
      dia[comidaId] = registro;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _claveRegistros,
      jsonEncode(
        todos.map(
          (k, v) => MapEntry(k, v.map((id, r) => MapEntry(id, r.toJson()))),
        ),
      ),
    );
    cambios.value++;
  }

  Future<ConfigNutricion> cargarConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final texto = prefs.getString(_claveConfig);
    if (texto == null) return const ConfigNutricion();
    try {
      return ConfigNutricion.fromJson(jsonDecode(texto) as Map<String, dynamic>);
    } catch (_) {
      return const ConfigNutricion();
    }
  }

  Future<void> guardarConfig(ConfigNutricion config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_claveConfig, jsonEncode(config.toJson()));
    cambios.value++;
  }
}