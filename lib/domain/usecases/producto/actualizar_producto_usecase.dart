import '../../entities/index.dart';
import '../../repositories/index.dart';

/// Caso de uso: Actualizar un producto existente.
class ActualizarProductoUseCase {
  final ProductoRepository _repository;

  ActualizarProductoUseCase(this._repository);

  Future<Producto> call(Producto producto) => _repository.actualizar(producto);
}
