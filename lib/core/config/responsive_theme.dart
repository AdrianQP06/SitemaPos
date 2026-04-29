import 'package:flutter/material.dart';

/// Tamaños de pantalla para diseño responsive.
enum ScreenSize {
  small,   // Teléfonos
  medium,  // Tablets
  large,   // Escritorio / tablets grandes
}

/// Configuración responsive de la aplicación.
/// Define tamaños para pequeño, mediano y grande según el dispositivo.
class ResponsiveTheme {
  ResponsiveTheme._();

  // Breakpoints (ancho en lógica de píxeles)
  static const double _breakpointSmall = 600;
  static const double _breakpointMedium = 840;
  static const double _breakpointLarge = 1200;

  /// Obtiene el tamaño de pantalla según el ancho disponible.
  static ScreenSize getScreenSize(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < _breakpointSmall) return ScreenSize.small;
    if (width < _breakpointMedium) return ScreenSize.medium;
    return ScreenSize.large;
  }

  /// Indica si es pantalla pequeña (teléfono).
  static bool isSmall(BuildContext context) =>
      getScreenSize(context) == ScreenSize.small;

  /// Indica si es pantalla mediana (tablet).
  static bool isMedium(BuildContext context) =>
      getScreenSize(context) == ScreenSize.medium;

  /// Indica si es pantalla grande (escritorio).
  static bool isLarge(BuildContext context) =>
      getScreenSize(context) == ScreenSize.large;

  /// Espaciado horizontal de contenido principal.
  static double horizontalPadding(BuildContext context) {
    switch (getScreenSize(context)) {
      case ScreenSize.small:
        return 16;
      case ScreenSize.medium:
        return 24;
      case ScreenSize.large:
        return 32;
    }
  }

  /// Espaciado vertical estándar.
  static double verticalSpacing(BuildContext context) {
    switch (getScreenSize(context)) {
      case ScreenSize.small:
        return 8;
      case ScreenSize.medium:
        return 12;
      case ScreenSize.large:
        return 16;
    }
  }

  /// Tamaño de íconos.
  static double iconSize(BuildContext context) {
    switch (getScreenSize(context)) {
      case ScreenSize.small:
        return 24;
      case ScreenSize.medium:
        return 28;
      case ScreenSize.large:
        return 32;
    }
  }

  /// Tamaño de fuente para títulos.
  static double titleFontSize(BuildContext context) {
    switch (getScreenSize(context)) {
      case ScreenSize.small:
        return 20;
      case ScreenSize.medium:
        return 24;
      case ScreenSize.large:
        return 28;
    }
  }

  /// Tamaño de fuente para subtítulos.
  static double subtitleFontSize(BuildContext context) {
    switch (getScreenSize(context)) {
      case ScreenSize.small:
        return 14;
      case ScreenSize.medium:
        return 16;
      case ScreenSize.large:
        return 18;
    }
  }

  /// Tamaño de fuente para cuerpo de texto.
  static double bodyFontSize(BuildContext context) {
    switch (getScreenSize(context)) {
      case ScreenSize.small:
        return 14;
      case ScreenSize.medium:
        return 15;
      case ScreenSize.large:
        return 16;
    }
  }

  /// Ancho máximo del contenido (para centrar en pantallas grandes).
  static double? maxContentWidth(BuildContext context) {
    if (getScreenSize(context) == ScreenSize.large) {
      return _breakpointLarge;
    }
    return null;
  }

  /// Número de columnas para grids (productos, etc.).
  static int gridColumns(BuildContext context) {
    switch (getScreenSize(context)) {
      case ScreenSize.small:
        return 1;
      case ScreenSize.medium:
        return 2;
      case ScreenSize.large:
        return 3;
    }
  }
}
