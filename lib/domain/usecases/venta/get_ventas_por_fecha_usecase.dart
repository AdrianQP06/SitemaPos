import '../../entities/index.dart';
import '../../repositories/index.dart';

/// Caso de uso: Obtener ventas por rango de fechas.
class GetVentasPorFechaUseCase {
  final VentaRepository _repository;

  GetVentasPorFechaUseCase(this._repository);

  Future<List<Venta>> call(
    DateTime inicio,
    DateTime fin, {
    OrigenStock? origenStock,
    String? origenTiendaId,
  }) =>
      _repository.obtenerPorRangoFechas(
        inicio,
        fin,
        origenStock: origenStock,
        origenTiendaId: origenTiendaId,
      );
}
