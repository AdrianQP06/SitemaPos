import '../../entities/index.dart';
import '../../repositories/index.dart';

/// Caso de uso: Registrar una nueva venta.
/// Persiste y descuenta stock en una sola transacción.
class CrearVentaUseCase {
  final VentaRepository _ventaRepository;

  CrearVentaUseCase(this._ventaRepository);

  Future<Venta> call(Venta venta, List<VentaDetalle> detalles) async {
    return _ventaRepository.crearVentaTransaccional(venta, detalles);
  }
}
