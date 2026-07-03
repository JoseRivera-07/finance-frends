import 'package:flutter/material.dart';

/// Colores y tema centralizados de la app.
class AppTheme {
  AppTheme._();

  // Colores semánticos para transacciones
  static const Color expenseColor = Color(0xFFE53935); // rojo - gasto
  static const Color incomeColor = Color(0xFF43A047); // verde - ingreso

  static const Color primaryColor = Color(0xFF3D5AFE);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: const Color(0xFFF7F8FA),
      appBarTheme: const AppBarTheme(centerTitle: true, elevation: 0),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        elevation: 2,
      ),
    );
  }
}
