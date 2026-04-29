import '../../repositories/tienda_repository.dart';

/// Caso de uso: Eliminar una tienda.
class EliminarTiendaUseCase {
  final TiendaRepository _repository;

  EliminarTiendaUseCase(this._repository);

  Future<void> call(String id) => _repository.eliminar(id);
}
