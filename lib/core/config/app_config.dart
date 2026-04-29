/// Configuración del servidor remoto.
/// Las credenciales están hardcodeadas para este despliegue específico.
/// El usuario final no configura nada — la sincronización es automática.
class AppConfig {
  AppConfig._();

  static const String baseUrl  = 'https://tienda-luna.vercel.app';
  static const String storeId  = 'cmo0k4r3o0000hor4hg9sq0vx';
  static const String deviceId = 'device-luna-pos-001';
  static const String jwtSecret =
      'tienda-luna-jwt-cambiar-en-produccion-min-32chars';

  static const String syncBatchUrl = '$baseUrl/api/sync/batch';
  static const String productsUrl  = '$baseUrl/api/products';

  /// URL del listado de productos (GET), con [productsListQuery] si está definida.
  static String get productsCatalogUrl {
    final q = productsListQuery.trim();
    if (q.isEmpty) return productsUrl;
    return '$productsUrl?$q';
  }

  /// Opcional: query para el GET del catálogo (sin `?` inicial).
  /// Muchos backends filtran inactivos: prueba `includeInactive=true` o `status=all`
  /// si el interruptor no refleja el estado del servidor.
  static const String productsListQuery = '';
}
