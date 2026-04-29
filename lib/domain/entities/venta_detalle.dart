import 'package:equatable/equatable.dart';

/// Entidad que representa un item en el detalle de una venta.
class VentaDetalle extends Equatable {
  final String id;
  final String ventaId;
  final String productoId;
  final String? nombreProducto;
  final String? codigoProducto;
  final int cantidad;
  final double precioUnitario;
  final double subtotal;
  final double descuento;
  final bool ventaPorCaja;
  final bool ventaPorLibra;
  final int? unidadesPorCaja;

  const VentaDetalle({
    required this.id,
    required this.ventaId,
    required this.productoId,
    this.nombreProducto,
    this.codigoProducto,
    required this.cantidad,
    required this.precioUnitario,
    required this.subtotal,
    this.descuento = 0,
    this.ventaPorCaja = false,
    this.ventaPorLibra = false,
    this.unidadesPorCaja,
  });

  /// Cantidad mostrada al usuario: cajas/libras si aplica, sinon unidades.
  int get cantidadDisplay {
    if (ventaPorCaja && unidadesPorCaja != null && unidadesPorCaja! > 0) {
      return cantidad ~/ unidadesPorCaja!;
    }
    return cantidad;
  }

  /// Etiqueta de unidad para mostrar: "cajas", "libras" o "unidades".
  String get unidadDisplay {
    if (ventaPorCaja) return 'cajas';
    if (ventaPorLibra) return 'libras';
    return 'unidades';
  }

  @override
  List<Object?> get props => [id, ventaId, productoId, cantidad];
}
