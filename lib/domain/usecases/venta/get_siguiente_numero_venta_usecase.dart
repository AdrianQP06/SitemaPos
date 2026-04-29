import '../../repositories/index.dart';

/// Caso de uso: obtener el siguiente correlativo de venta.
class GetSiguienteNumeroVentaUseCase {
  final VentaRepository _repository;

  GetSiguienteNumeroVentaUseCase(this._repository);

  Future<String> call() => _repository.obtenerSiguienteNumeroVenta();
}
