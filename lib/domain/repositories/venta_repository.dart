import '../entities/index.dart';

/// Contrato del repositorio de ventas (capa dominio).
abstract class VentaRepository {
  Future<List<Venta>> obtenerTodas({
    OrigenStock? origenStock,
    String? origenTiendaId,
  });
  Future<List<Venta>> obtenerPorRangoFechas(
    DateTime inicio,
    DateTime fin, {
    OrigenStock? origenStock,
    String? origenTiendaId,
  });
  Future<Venta?> obtenerPorId(String id);
  Future<String> obtenerSiguienteNumeroVenta();
  Future<Venta> crearVenta(Venta venta, List<VentaDetalle> detalles);
  Future<Venta> crearVentaTransaccional(
    Venta venta,
    List<VentaDetalle> detalles,
  );
  Future<Venta> actualizarVenta(Venta venta, List<VentaDetalle> detalles);
  Future<void> eliminar(String id);
}
