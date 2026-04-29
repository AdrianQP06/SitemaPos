import '../../entities/index.dart';
import '../../repositories/index.dart';

/// Caso de uso: Buscar productos por ubicación (almacén central o tienda).
class SearchProductosPorUbicacionUseCase {
  final ProductoRepository _repository;

  SearchProductosPorUbicacionUseCase(this._repository);

  Future<List<Producto>> call(String query, {String? tiendaId}) =>
      _repository.buscarPorUbicacion(query, tiendaId: tiendaId);
}
