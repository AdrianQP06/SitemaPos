import '../../entities/index.dart';
import '../../repositories/index.dart';

/// Caso de uso: Obtener productos por ubicación (almacén central o tienda).
class GetProductosPorUbicacionUseCase {
  final ProductoRepository _repository;

  GetProductosPorUbicacionUseCase(this._repository);

  Future<List<Producto>> call({String? tiendaId}) =>
      _repository.obtenerTodosPorUbicacion(tiendaId: tiendaId);
}
