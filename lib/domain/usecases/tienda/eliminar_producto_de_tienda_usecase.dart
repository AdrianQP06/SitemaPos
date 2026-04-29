import '../../repositories/tienda_repository.dart';

/// Caso de uso: Quitar un producto de una tienda (solo de producto_stock_tienda, no del almacén).
class EliminarProductoDeTiendaUseCase {
  final TiendaRepository _repository;

  EliminarProductoDeTiendaUseCase(this._repository);

  Future<void> call(String productoId, String tiendaId) =>
      _repository.eliminarProductoDeTienda(productoId, tiendaId);
}
