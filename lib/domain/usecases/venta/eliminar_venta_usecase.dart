import '../../repositories/index.dart';

/// Caso de uso: Eliminar una venta y sus detalles.
class EliminarVentaUseCase {
  final VentaRepository _repository;

  EliminarVentaUseCase(this._repository);

  Future<void> call(String id) => _repository.eliminar(id);
}
