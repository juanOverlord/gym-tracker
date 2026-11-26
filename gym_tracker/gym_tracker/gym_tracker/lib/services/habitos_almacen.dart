import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/habito.dart';

/// Guarda los hábitos propios y lo registrado en cada día.
class AlmacenHabitos {
  static const _claveHabitos = 'habitos_definidos';
  static const _claveRegistros = 'habitos_registros';

  /// Sube cada vez que cambian hábitos, registros o metas.
  static final ValueNotifier<int> cambios = ValueNotifier<int>(0);

  Future<List<Habito>> cargarHabitos() async {
    final prefs = await SharedPreferences.getInstance();
    final texto = prefs.getString(_claveHabitos);
    if (texto == null) return [];
    final lista = jsonDecode(texto) as List;
    return lista
        .map((e) => Habito.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> guardarHabitos(List<Habito> habitos) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _claveHabitos,
      jsonEncode(habitos.map((h) => h.toJson()).toList()),
    );
    cambios.value++;
  }

  Future<Map<String, RegistroDia>> cargarRegistros() async {
    final prefs = await SharedPreferences.getInstance();
    final texto = prefs.getString(_claveRegistros);
    if (texto == null) return {};
    final mapa = jsonDecode(texto) as Map<String, dynamic>;
    return mapa.map(
      (k, v) => MapEntry(k, RegistroDia.fromJson(v as Map<String, dynamic>)),
    );
  }

  Future<void> guardarRegistro(String clave, RegistroDia registro) async {
    final todos = await cargarRegistros();
    todos[clave] = registro;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _claveRegistros,
      jsonEncode(todos.map((k, v) => MapEntry(k, v.toJson()))),
    );
    cambios.value++;
  }
}