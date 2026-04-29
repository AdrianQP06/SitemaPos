import '../../entities/index.dart';
import '../../repositories/index.dart';

/// Caso de uso: Crear un nuevo producto.
class CrearProductoUseCase {
  final ProductoRepository _repository;

  CrearProductoUseCase(this._repository);

  Future<Producto> call(Producto producto) => _repository.crear(producto);
}
