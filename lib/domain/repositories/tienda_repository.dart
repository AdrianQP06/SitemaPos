import '../entities/index.dart';

/// Contrato del repositorio de tiendas (capa dominio).
abstract class TiendaRepository {
  Future<List<Tienda>> obtenerTodas();
  Future<Tienda?> obtenerPorId(String id);
  Future<Tienda> crear(Tienda tienda);
  Future<Tienda> actualizar(Tienda tienda);
  Future<void> eliminar(String id);
  Future<void> eliminarProductoDeTienda(String productoId, String tiendaId);
  Future<void> agregarStockEnTienda(String productoId, String tiendaId, int cantidad);
}
