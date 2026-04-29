import '../../entities/index.dart';
import '../../repositories/tienda_repository.dart';

/// Caso de uso: Obtener todas las tiendas.
class GetTiendasUseCase {
  final TiendaRepository _repository;

  GetTiendasUseCase(this._repository);

  Future<List<Tienda>> call() => _repository.obtenerTodas();
}
