import '../entities/index.dart';

/// Contrato del repositorio de productos (capa dominio).
abstract class ProductoRepository {
  Future<List<Producto>> obtenerTodos();
  Future<List<Producto>> obtenerTodosPorUbicacion({String? tiendaId});
  Future<List<Producto>> buscarPorNombre(String query);
  Future<List<Producto>> buscarPorUbicacion(String query, {String? tiendaId});
  Future<List<Producto>> buscarPorCodigo(String codigo);
  Future<List<Producto>> obtenerConStockBajo();
  Future<Producto?> obtenerPorId(String id);
  Future<Producto> crear(Producto producto);
  Future<Producto> actualizar(Producto producto);
  Future<void> eliminar(String id);
  Future<void> actualizarStock(String productoId, int cantidad);
}
