import '../../repositories/index.dart';

/// Caso de uso: Eliminar un producto.
class EliminarProductoUseCase {
  final ProductoRepository _repository;

  EliminarProductoUseCase(this._repository);

  Future<void> call(String id) => _repository.eliminar(id);
}
