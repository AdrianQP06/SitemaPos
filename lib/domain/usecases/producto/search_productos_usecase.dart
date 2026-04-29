import '../../entities/index.dart';
import '../../repositories/index.dart';

/// Caso de uso: Buscar productos por nombre o código.
class SearchProductosUseCase {
  final ProductoRepository _repository;

  SearchProductosUseCase(this._repository);

  Future<List<Producto>> call(String query) {
    if (query.trim().isEmpty) {
      return _repository.obtenerTodos();
    }
    return _repository.buscarPorNombre(query);
  }
}
