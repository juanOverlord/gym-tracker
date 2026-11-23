import 'package:flutter/foundation.dart';
import '../services/almacen.dart';
import 'formato.dart';

/// Los pesos se guardan siempre en kilogramos. Aquí se convierten para
/// mostrarlos y para leer lo que el usuario escribe (kg o lb).
class Unidades {
  Unidades._();

  static const double _kgPorLb = 0.45359237;
  static final ValueNotifier<bool> usaLibras = ValueNotifier<bool>(false);

  static bool get libras => usaLibras.value;
  static String get etiqueta => libras ? 'lb' : 'kg';

  /// De kg (lo guardado) a la unidad elegida.
  static double aMostrar(double kg) => libras ? kg / _kgPorLb : kg;

  /// De la unidad elegida (lo que se escribe) a kg (lo guardado).
  static double aKg(double valor) => libras ? valor * _kgPorLb : valor;

  static double _redondeo(double v) => (v * 10).round() / 10;

  /// Número listo para mostrar, sin unidad. Ejemplo: 52.5
  static String numero(double kg) => formatoNumero(_redondeo(aMostrar(kg)));

  /// Número con unidad. Ejemplo: "52.5 kg"
  static String texto(double kg) => '${numero(kg)} $etiqueta';

  /// Cambia entre kg y lb y guarda la preferencia.
  /// La pantalla se actualiza al instante; el guardado va después.
  static Future<void> alternar() async {
    final nuevo = !usaLibras.value;
    usaLibras.value = nuevo;
    final almacen = Almacen();
    final actuales = await almacen.cargarAjustes();
    await almacen.guardarAjustes(actuales.copyWith(usarLibras: nuevo));
  }
}