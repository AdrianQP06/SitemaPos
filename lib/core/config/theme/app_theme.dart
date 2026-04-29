import 'package:flutter/material.dart';

/// Colores centralizados de la aplicación.
/// Ajusta aquí todos los colores para mantener consistencia en toda la app.
class AppColors {
  AppColors._();

  // ========== COLORES PRINCIPALES ==========
  static const Color primary = Colors.green;
  static const Color secondary = Colors.greenAccent;
  static const Color primaryContainer = Color(0xFFBBDEFB);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onPrimaryContainer = Color(0xFF000000);

  // ========== COLORES DE TEXTO ==========
  static const Color textPrimary = Color(0xFF000000);
  static const Color textSecondary = Color(0xFF757575);
  static const Color textOnPrimary = Color(0xFFFFFFFF);
  static const Color textOnDark = Color(0xFFFFFFFF);

  // ========== COLORES DE FONDO ==========
  static const Color background = Color(0xFFFFFFFF);
  static const Color backgroundSecondary = Color(0xFFF5F5F5);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color cardBackground = Color(0xFFFFFFFF);

  // ========== COLORES SEMÁNTICOS ==========
  static const Color error = Colors.red;
  static const Color errorLight = Color(0xFFFFEBEE);
  static const Color onError = Color(0xFFFFFFFF);

  static const Color success = Colors.green;
  static const Color successLight = Color(0xFFE8F5E9);

  static const Color warning = Colors.orange;
  static const Color warningLight = Color(0xFFFFF3E0);
  static const Color warningDark = Color(0xFFE65100);

  static const Color info = Colors.blue;
  static const Color infoLight = Color(0xFFE3F2FD);

  // ========== COLORES DE ESTADO (Inventario, etc.) ==========
  static const Color stockBajo = Colors.orange;
  static const Color stockBajoBackground = Color(0xFFFFF3E0);
  static const Color stockBajoText = Color(0xFFE65100);

  static const Color delete = Colors.red;
  static const Color deleteLight = Color(0xFFFFEBEE);

  // ========== COLORES NEUTROS ==========
  static const Color border = Color(0xFFE0E0E0);
  static const Color divider = Color(0xFFE0E0E0);
  static const Color shadow = Color(0xFF9E9E9E);
  static const Color icon = Color(0xFF000000);
  static const Color iconMuted = Color(0xFF757575);

  // ========== COLORES DE UI ESPECÍFICOS ==========
  static const Color headerIcon = Color(0xFF000000);
  static const Color cardTitle = Color(0xFF212121);
  static const Color cardDescription = Color(0xFF777575);
}

/// Configuración del tema de la aplicación.
/// Usa AppColors para mantener consistencia.
class AppTheme {
  AppTheme._();

  /// Tema principal (modo claro)
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.light(
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        primaryContainer: AppColors.primaryContainer,
        onPrimaryContainer: AppColors.onPrimaryContainer,
        secondary: AppColors.secondary,
        error: AppColors.error,
        onError: AppColors.onError,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
      ),
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
        titleTextStyle: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: AppColors.textOnPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardBackground,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: AppColors.surface,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 8,
        height: 65,
        indicatorColor: AppColors.primary.withValues(alpha: 0.2),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.textPrimary,
        contentTextStyle: const TextStyle(color: AppColors.textOnPrimary),
        actionTextColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
      ),
      dividerTheme: const DividerThemeData(color: AppColors.divider),
    );
  }

  /// Tema modo oscuro (por si se necesita en el futuro)
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.dark(
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        secondary: AppColors.secondary,
        error: AppColors.error,
        surface: const Color(0xFF121212),
      ),
      cardTheme: CardThemeData(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
      ),
    );
  }
}
