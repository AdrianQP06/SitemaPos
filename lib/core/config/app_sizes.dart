import 'package:flutter/material.dart';

/// Clase centralizada para manejar todos los tamaños y diseño responsive de la aplicación.
/// Utiliza un sistema de escalado basado en la dimensión más corta y la orientación del dispositivo.
class AppSizes {
  // ========================================
  // CONFIGURACIÓN DE ESCALADO
  // ========================================

  /// Referencia base para dispositivos pequeños (ancho en px)
  static const double _baseWidth = 360.0;

  /// Factor de reducción para orientación vertical (portrait)
  static const double _portraitScaleReduction = 0.85;

  /// Límites del factor de escala
  static const double _minScaleFactor = 0.7;
  static const double _maxScaleFactor = 1.5;

  /// Límites del factor de escala de texto
  static const double _minTextScaleFactor = 0.8;
  static const double _maxTextScaleFactor = 1.2;

  // ========================================
  // BREAKPOINTS PARA DIFERENTES DISPOSITIVOS
  // ========================================

  static const double _smallScreenBreakpoint = 480.0;
  static const double _mediumScreenBreakpoint = 600.0;
  static const double _largeScreenBreakpoint = 840.0;
  static const double _extraLargeScreenBreakpoint = 1200.0;

  // ========================================
  // DETECCIÓN DE ORIENTACIÓN Y TAMAÑO
  // ========================================

  /// Verifica si el dispositivo está en orientación vertical
  static bool isPortrait(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return size.height > size.width;
  }

  /// Verifica si el dispositivo está en orientación horizontal
  static bool isLandscape(BuildContext context) => !isPortrait(context);

  /// Obtiene la orientación como enum de Flutter
  static Orientation getOrientation(BuildContext context) {
    return MediaQuery.of(context).orientation;
  }

  /// Verifica si es una pantalla pequeña (smartphone pequeño)
  static bool isSmallScreen(BuildContext context) {
    return MediaQuery.of(context).size.shortestSide < _mediumScreenBreakpoint;
  }

  /// Verifica si es una pantalla mediana (smartphone grande / tablet pequeña)
  static bool isMediumScreen(BuildContext context) {
    final shortestSide = MediaQuery.of(context).size.shortestSide;
    return shortestSide >= _mediumScreenBreakpoint &&
        shortestSide < _extraLargeScreenBreakpoint;
  }

  /// Verifica si es una pantalla grande (tablet / desktop)
  static bool isLargeScreen(BuildContext context) {
    return MediaQuery.of(context).size.shortestSide >=
        _extraLargeScreenBreakpoint;
  }

  /// Obtiene la dimensión más corta de la pantalla
  static double getShortestSide(BuildContext context) {
    return MediaQuery.of(context).size.shortestSide;
  }

  /// Obtiene el ancho de la pantalla
  static double getWidth(BuildContext context) {
    return MediaQuery.of(context).size.width;
  }

  /// Obtiene el alto de la pantalla
  static double getHeight(BuildContext context) {
    return MediaQuery.of(context).size.height;
  }

  // ========================================
  // FACTORES DE ESCALA
  // ========================================

  /// Calcula el factor de escala basado en el tamaño y orientación del dispositivo
  static double getScaleFactor(BuildContext context) {
    final shortestSide = getShortestSide(context);
    double factor = shortestSide / _baseWidth;

    // Ajustar según orientación
    if (isPortrait(context)) {
      factor *= _portraitScaleReduction;
    }

    return factor.clamp(_minScaleFactor, _maxScaleFactor);
  }

  /// Obtiene el factor de escala para texto (considera accesibilidad)
  static double getTextScaleFactor(BuildContext context) {
    return MediaQuery.textScalerOf(context)
        .scale(1)
        .clamp(_minTextScaleFactor, _maxTextScaleFactor);
  }

  // ========================================
  // TAMAÑOS BASE
  // ========================================

  static double small(BuildContext context) => 16 * getScaleFactor(context);
  static double medium(BuildContext context) => 18 * getScaleFactor(context);
  static double large(BuildContext context) => 20 * getScaleFactor(context);
  static double extraLarge(BuildContext context) =>
      24 * getScaleFactor(context);

  // ========================================
  // ESPACIADOS (GAPS/PADDING/MARGIN)
  // ========================================

  static double gapTiny(BuildContext context) => 4 * getScaleFactor(context);
  static double gapSmall(BuildContext context) => 8 * getScaleFactor(context);
  static double gapMedium(BuildContext context) => 16 * getScaleFactor(context);
  static double gapLarge(BuildContext context) => 24 * getScaleFactor(context);
  static double gapExtraLarge(BuildContext context) =>
      32 * getScaleFactor(context);

  // ========================================
  // RADIOS DE BORDES
  // ========================================

  static double radiusSmall(BuildContext context) =>
      8 * getScaleFactor(context);
  static double radiusMedium(BuildContext context) =>
      12 * getScaleFactor(context);
  static double radiusLarge(BuildContext context) =>
      16 * getScaleFactor(context);
  static double radiusExtraLarge(BuildContext context) =>
      24 * getScaleFactor(context);
  static double radiusCircular(BuildContext context) =>
      999 * getScaleFactor(context);

  // ========================================
  // TAMAÑOS DE ICONOS
  // ========================================

  static double iconTiny(BuildContext context) => 20 * getScaleFactor(context);
  static double iconSmall(BuildContext context) => 24 * getScaleFactor(context);
  static double iconMedium(BuildContext context) => 28 * getScaleFactor(context);
  static double iconLarge(BuildContext context) => 34 * getScaleFactor(context);
  static double iconExtraLarge(BuildContext context) =>
      48 * getScaleFactor(context);

  // ========================================
  // TAMAÑOS DE FUENTES - TÍTULOS
  // ========================================

  static double fontSizeSmallTitle(BuildContext context) =>
      29 * getScaleFactor(context) * getTextScaleFactor(context);

  static double fontSizeMediumTitle(BuildContext context) =>
      28 * getScaleFactor(context) * getTextScaleFactor(context);

  static double fontSizeLargeTitle(BuildContext context) =>
      32 * getScaleFactor(context) * getTextScaleFactor(context);

  static double fontSizeExtraLargeTitle(BuildContext context) =>
      40 * getScaleFactor(context) * getTextScaleFactor(context);

  // ========================================
  // TAMAÑOS DE FUENTES - TEXTO
  // ========================================

  static double fontSizeTiny(BuildContext context) =>
      14 * getScaleFactor(context) * getTextScaleFactor(context);

  static double fontSizeSmallText(BuildContext context) =>
      16 * getScaleFactor(context) * getTextScaleFactor(context);

  static double fontSizeMediumText(BuildContext context) =>
      18 * getScaleFactor(context) * getTextScaleFactor(context);

  static double fontSizeLargeText(BuildContext context) =>
      20 * getScaleFactor(context) * getTextScaleFactor(context);

  static double fontSizeExtraLargeText(BuildContext context) =>
      22 * getScaleFactor(context) * getTextScaleFactor(context);

  // ========================================
  // ANCHOS MÁXIMOS PARA CONTENIDO
  // ========================================

  static const double cardMaxWidthSmall = 400.0;
  static const double cardMaxWidthMedium = 500.0;
  static const double cardMaxWidthLarge = 700.0;
  static const double cardMaxWidthExtraLarge = 900.0;

  static const double contentMaxWidthSmall = 600.0;
  static const double contentMaxWidthMedium = 900.0;
  static const double contentMaxWidthLarge = 1200.0;
  static const double contentMaxWidthExtraLarge = 1600.0;

  // ========================================
  // MÉTODOS CONDICIONALES POR ORIENTACIÓN
  // ========================================

  /// Devuelve un valor diferente según la orientación
  static T orientationValue<T>(
    BuildContext context, {
    required T portrait,
    required T landscape,
  }) {
    return isPortrait(context) ? portrait : landscape;
  }

  /// Número de columnas adaptativo para GridView
  static int getGridColumns(
    BuildContext context, {
    int portraitColumns = 2,
    int landscapeColumns = 3,
  }) {
    return orientationValue(
      context,
      portrait: portraitColumns,
      landscape: landscapeColumns,
    );
  }

  /// AspectRatio adaptativo
  static double getAspectRatio(
    BuildContext context, {
    double portrait = 1.0,
    double landscape = 1.2,
  }) {
    return orientationValue(
      context,
      portrait: portrait,
      landscape: landscape,
    );
  }

  // ========================================
  // MÉTODOS RESPONSIVE POR TAMAÑO DE PANTALLA
  // ========================================

  /// Devuelve un valor según el tamaño de pantalla
  static double responsiveSize(
    BuildContext context, {
    double? small,
    double? medium,
    double? large,
    double? extraLarge,
  }) {
    small ??= AppSizes.small(context);
    medium ??= AppSizes.medium(context);
    large ??= AppSizes.large(context);
    extraLarge ??= AppSizes.extraLarge(context);

    final shortestSide = getShortestSide(context);

    if (shortestSide < _smallScreenBreakpoint) {
      return small;
    } else if (shortestSide < _mediumScreenBreakpoint) {
      return medium;
    } else if (shortestSide < _largeScreenBreakpoint) {
      return large;
    } else if (shortestSide < _extraLargeScreenBreakpoint) {
      return extraLarge;
    } else {
      return extraLarge * 1.2;
    }
  }

  /// Devuelve un valor según el tamaño de pantalla (genérico)
  static T responsiveValue<T>(
    BuildContext context, {
    required T small,
    required T medium,
    required T large,
    required T extraLarge,
  }) {
    final shortestSide = getShortestSide(context);

    if (shortestSide < _smallScreenBreakpoint) {
      return small;
    } else if (shortestSide < _mediumScreenBreakpoint) {
      return medium;
    } else if (shortestSide < _largeScreenBreakpoint) {
      return large;
    } else {
      return extraLarge;
    }
  }

  // ========================================
  // HELPERS PARA PADDING
  // ========================================

  /// Padding responsive estándar
  static double responsivePadding(BuildContext context) {
    return responsiveSize(
      context,
      small: gapSmall(context),
      medium: gapMedium(context),
      large: gapLarge(context),
      extraLarge: gapExtraLarge(context),
    );
  }

  /// Padding adaptativo según orientación
  static EdgeInsets getAdaptivePadding(
    BuildContext context, {
    double? horizontal,
    double? vertical,
  }) {
    if (isPortrait(context)) {
      return EdgeInsets.symmetric(
        horizontal: horizontal ?? gapMedium(context),
        vertical: vertical ?? gapMedium(context),
      );
    } else {
      return EdgeInsets.symmetric(
        horizontal: horizontal ?? gapLarge(context),
        vertical: vertical ?? gapSmall(context),
      );
    }
  }

  /// Padding simétrico responsive
  static EdgeInsets symmetricPadding(
    BuildContext context, {
    double? horizontal,
    double? vertical,
  }) {
    return EdgeInsets.symmetric(
      horizontal: horizontal ?? gapMedium(context),
      vertical: vertical ?? gapMedium(context),
    );
  }

  /// Padding completo responsive
  static EdgeInsets allPadding(BuildContext context, [double? value]) {
    return EdgeInsets.all(value ?? gapMedium(context));
  }

  // ========================================
  // HELPERS PARA RADIO DE BORDES
  // ========================================

  /// Radio responsive estándar
  static double responsiveRadius(BuildContext context) {
    return responsiveSize(
      context,
      small: radiusSmall(context),
      medium: radiusMedium(context),
      large: radiusLarge(context),
      extraLarge: radiusExtraLarge(context),
    );
  }

  /// BorderRadius circular responsive
  static BorderRadius circularBorderRadius(
      BuildContext context, [double? radius]) {
    return BorderRadius.circular(radius ?? radiusMedium(context));
  }

  // ========================================
  // HELPERS PARA ANCHOS MÁXIMOS
  // ========================================

  /// Ancho máximo para cards según tamaño de pantalla
  static double getCardMaxWidth(BuildContext context) {
    return responsiveValue(
      context,
      small: cardMaxWidthSmall,
      medium: cardMaxWidthMedium,
      large: cardMaxWidthLarge,
      extraLarge: cardMaxWidthExtraLarge,
    );
  }

  /// Ancho máximo para contenido según tamaño de pantalla
  static double getContentMaxWidth(BuildContext context) {
    return responsiveValue(
      context,
      small: contentMaxWidthSmall,
      medium: contentMaxWidthMedium,
      large: contentMaxWidthLarge,
      extraLarge: contentMaxWidthExtraLarge,
    );
  }

  // ========================================
  // HELPERS AVANZADOS
  // ========================================

  /// Tamaño de fuente adaptativo personalizado
  static double getAdaptiveFontSize(
    BuildContext context, {
    required double baseSize,
    double portraitScale = 1.0,
    double landscapeScale = 0.9,
  }) {
    final scale = orientationValue(
      context,
      portrait: portraitScale,
      landscape: landscapeScale,
    );
    return baseSize *
        scale *
        getScaleFactor(context) *
        getTextScaleFactor(context);
  }

  /// Espaciado vertical responsive (para Columns)
  static SizedBox verticalSpace(BuildContext context, [double? multiplier]) {
    return SizedBox(height: gapMedium(context) * (multiplier ?? 1.0));
  }

  /// Espaciado horizontal responsive (para Rows)
  static SizedBox horizontalSpace(BuildContext context, [double? multiplier]) {
    return SizedBox(width: gapMedium(context) * (multiplier ?? 1.0));
  }

  /// Divider responsive
  static Divider responsiveDivider(BuildContext context, {Color? color}) {
    return Divider(
      height: gapMedium(context),
      thickness: 1,
      color: color,
    );
  }
}
