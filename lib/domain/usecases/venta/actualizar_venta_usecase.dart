import '../../entities/index.dart';
import '../../repositories/index.dart';

class ActualizarVentaUseCase {
  final VentaRepository _repository;
  const ActualizarVentaUseCase(this._repository);

  Future<Venta> call(Venta venta, List<VentaDetalle> detalles) {
    return _repository.actualizarVenta(venta, detalles);
  }
}
