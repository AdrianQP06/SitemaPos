import 'package:uuid/uuid.dart';

import '../../entities/index.dart';
import '../../repositories/tienda_repository.dart';

/// Caso de uso: Crear una tienda.
class CrearTiendaUseCase {
  final TiendaRepository _repository;

  CrearTiendaUseCase(this._repository);

  Future<Tienda> call({required String nombre, String? codigo}) async {
    final tienda = Tienda(
      id: const Uuid().v4(),
      nombre: nombre,
      codigo: codigo,
    );
    return _repository.crear(tienda);
  }
}
