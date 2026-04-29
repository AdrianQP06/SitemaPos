import '../../entities/index.dart';
import '../../repositories/index.dart';

/// Caso de uso: Obtener todas las ventas.
class GetVentasUseCase {
  final VentaRepository _repository;

  GetVentasUseCase(this._repository);

  Future<List<Venta>> call({
    OrigenStock? origenStock,
    String? origenTiendaId,
  }) =>
      _repository.obtenerTodas(
        origenStock: origenStock,
        origenTiendaId: origenTiendaId,
      );
}
