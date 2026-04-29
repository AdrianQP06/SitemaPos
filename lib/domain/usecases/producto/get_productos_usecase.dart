import '../../entities/index.dart';
import '../../repositories/index.dart';

/// Caso de uso: Obtener todos los productos.
class GetProductosUseCase {
  final ProductoRepository _repository;

  GetProductosUseCase(this._repository);

  Future<List<Producto>> call() => _repository.obtenerTodos();
}
