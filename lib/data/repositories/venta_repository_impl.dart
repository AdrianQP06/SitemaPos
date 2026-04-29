import '../../domain/entities/index.dart';
import '../../domain/repositories/index.dart';
import '../datasources/index.dart';
import '../models/index.dart';

/// Implementación del repositorio de ventas.
class VentaRepositoryImpl implements VentaRepository {
  final VentaLocalDataSource _dataSource;

  VentaRepositoryImpl(this._dataSource);

  @override
  Future<List<Venta>> obtenerTodas({
    OrigenStock? origenStock,
    String? origenTiendaId,
  }) async {
    return _dataSource.obtenerTodas(
      origenStock: origenStock?.name,
      origenTiendaId: origenTiendaId,
    );
  }

  @override
  Future<List<Venta>> obtenerPorRangoFechas(
    DateTime inicio,
    DateTime fin, {
    OrigenStock? origenStock,
    String? origenTiendaId,
  }) async {
    return _dataSource.obtenerPorRangoFechas(
      inicio,
      fin,
      origenStock: origenStock?.name,
      origenTiendaId: origenTiendaId,
    );
  }

  @override
  Future<Venta?> obtenerPorId(String id) async {
    return _dataSource.obtenerPorId(id);
  }

  @override
  Future<String> obtenerSiguienteNumeroVenta() async {
    return _dataSource.obtenerSiguienteNumeroVenta();
  }

  @override
  /// Delega siempre en [crearVentaTransaccional] para garantizar que
  /// el stock se descuente de forma atómica en cualquier ruta de código.
  @override
  Future<Venta> crearVenta(Venta venta, List<VentaDetalle> detalles) =>
      crearVentaTransaccional(venta, detalles);

  @override
  Future<Venta> crearVentaTransaccional(
    Venta venta,
    List<VentaDetalle> detalles,
  ) async {
    final ventaModel = VentaModel(
      id: venta.id,
      numeroVenta: venta.numeroVenta,
      fecha: venta.fecha,
      total: venta.total,
      subtotal: venta.subtotal,
      descuento: venta.descuento,
      cliente: venta.cliente,
      vendedor: venta.vendedor,
      estado: venta.estado,
      notas: venta.notas,
      fechaCreacion: venta.fechaCreacion,
      tiendaId: venta.tiendaId,
      origenStock: venta.origenStock,
      origenTiendaId: venta.origenTiendaId,
      tipoVenta: venta.tipoVenta,
      metodoPago: venta.metodoPago,
    );
    final detallesModel = detalles
        .map((d) => VentaDetalleModel(
              id: d.id,
              ventaId: d.ventaId,
              productoId: d.productoId,
              nombreProducto: d.nombreProducto,
              codigoProducto: d.codigoProducto,
              cantidad: d.cantidad,
              precioUnitario: d.precioUnitario,
              subtotal: d.subtotal,
              descuento: d.descuento,
              ventaPorCaja: d.ventaPorCaja,
              unidadesPorCaja: d.unidadesPorCaja,
            ))
        .toList();
    return _dataSource.insertarTransaccional(ventaModel, detallesModel);
  }

  @override
  Future<Venta> actualizarVenta(Venta venta, List<VentaDetalle> detalles) async {
    final ventaModel = VentaModel(
      id: venta.id,
      numeroVenta: venta.numeroVenta,
      fecha: venta.fecha,
      total: venta.total,
      subtotal: venta.subtotal,
      descuento: venta.descuento,
      cliente: venta.cliente,
      vendedor: venta.vendedor,
      estado: venta.estado,
      notas: venta.notas,
      fechaCreacion: venta.fechaCreacion,
      tiendaId: venta.tiendaId,
      origenStock: venta.origenStock,
      origenTiendaId: venta.origenTiendaId,
      tipoVenta: venta.tipoVenta,
      metodoPago: venta.metodoPago,
      pagado: venta.pagado,
      vuelto: venta.vuelto,
    );
    final detallesModel = detalles
        .map((d) => VentaDetalleModel(
              id: d.id,
              ventaId: d.ventaId,
              productoId: d.productoId,
              nombreProducto: d.nombreProducto,
              codigoProducto: d.codigoProducto,
              cantidad: d.cantidad,
              precioUnitario: d.precioUnitario,
              subtotal: d.subtotal,
              descuento: d.descuento,
              ventaPorCaja: d.ventaPorCaja,
              ventaPorLibra: d.ventaPorLibra,
              unidadesPorCaja: d.unidadesPorCaja,
            ))
        .toList();
    return _dataSource.actualizarCompleta(ventaModel, detallesModel);
  }

  @override
  Future<void> eliminar(String id) async {
    return _dataSource.eliminar(id);
  }
}
