import 'package:shared_preferences/shared_preferences.dart';

/// Servicio para la configuración de ubicación del dispositivo.
/// En app única, null = almacén; con id = tienda activa.
class UbicacionService {
  static const _keyTiendaId = 'ubicacion_tienda_id';
  static const _keyNombre = 'ubicacion_nombre';

  /// true cuando la operación actual se realiza desde almacén.
  Future<bool> esAlmacen() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyTiendaId) == null;
  }

  /// En app única siempre está configurada; la tienda activa es opcional.
  Future<bool> estaConfigurado() async {
    return true;
  }

  Future<String?> getTiendaId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyTiendaId);
  }

  Future<String?> getNombreUbicacion() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyNombre);
  }

  /// Borra la tienda activa para volver a contexto de almacén.
  Future<void> limpiar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyTiendaId);
    await prefs.remove(_keyNombre);
  }

  Future<void> usarAlmacen() => limpiar();

  /// Guarda la tienda activa para operar en contexto de tienda.
  Future<void> guardarTienda({
    required String tiendaId,
    required String nombreTienda,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyTiendaId, tiendaId);
    await prefs.setString(_keyNombre, nombreTienda);
  }

  Future<String> getEtiquetaContexto() async {
    final nombre = await getNombreUbicacion();
    return nombre == null || nombre.trim().isEmpty ? 'Almacén' : nombre;
  }
}
