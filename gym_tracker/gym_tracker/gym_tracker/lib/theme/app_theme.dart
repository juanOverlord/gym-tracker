import 'package:flutter/material.dart';

class AppTheme {
  static const Color fondo = Color(0xFF0C0C0C);
  static const Color crema = Color(0xFFE9DCCE);
  static const Color metal = Color(0xFF9A9A92);

  static ThemeData get oscuro {
    const esquema = ColorScheme(
      brightness: Brightness.dark,
      primary: crema,
      onPrimary: Color(0xFF1C1814),
      primaryContainer: Color(0xFF2E2A25),
      onPrimaryContainer: crema,
      secondary: metal,
      onSecondary: Color(0xFF121212),
      secondaryContainer: Color(0xFF2A2A28),
      onSecondaryContainer: Color(0xFFE4E4DE),
      tertiary: Color(0xFFB9B9AE),
      onTertiary: Color(0xFF121212),
      error: Color(0xFFE57373),
      onError: Color(0xFF1A0000),
      surface: fondo,
      onSurface: Color(0xFFEDEDE8),
      onSurfaceVariant: Color(0xFFA8A8A0),
      outline: Color(0xFF5E5E5A),
      outlineVariant: Color(0xFF3A3A37),
      surfaceContainerLowest: Color(0xFF080808),
      surfaceContainerLow: Color(0xFF151515),
      surfaceContainer: Color(0xFF1A1A1A),
      surfaceContainerHigh: Color(0xFF202020),
      surfaceContainerHighest: Color(0xFF282828),
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: Color(0xFFEDEDE8),
      onInverseSurface: Color(0xFF1A1A1A),
      inversePrimary: Color(0xFF5B5148),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: esquema,
      scaffoldBackgroundColor: fondo,
      appBarTheme: const AppBarTheme(
        backgroundColor: fondo,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF111111),
        surfaceTintColor: Colors.transparent,
        indicatorColor: const Color(0xFF2E2A25),
        iconTheme: WidgetStateProperty.resolveWith(
          (estados) => IconThemeData(
            color: estados.contains(WidgetState.selected) ? crema : metal,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (estados) => TextStyle(
            fontSize: 12,
            color: estados.contains(WidgetState.selected) ? crema : metal,
          ),
        ),
      ),
    );
  }
}