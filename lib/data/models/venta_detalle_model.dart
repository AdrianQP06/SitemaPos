import '../../domain/entities/index.dart';

/// Modelo de datos para detalle de venta.
class VentaDetalleModel extends VentaDetalle {
  const VentaDetalleModel({
    required super.id,
    required super.ventaId,
    required super.productoId,
    super.nombreProducto,
    super.codigoProducto,
    required super.cantidad,
    required super.precioUnitario,
    required super.subtotal,
    super.descuento = 0,
    super.ventaPorCaja = false,
    super.ventaPorLibra = false,
    super.unidadesPorCaja,
  });

  factory VentaDetalleModel.fromJson(Map<String, dynamic> json) {
    return VentaDetalleModel(
      id: json['id'] as String,
      ventaId: json['venta_id'] as String,
      productoId: json['producto_id'] as String,
      nombreProducto: json['nombre_producto'] as String?,
      codigoProducto: json['codigo_producto'] as String?,
      cantidad: json['cantidad'] as int,
      precioUnitario: (json['precio_unitario'] as num).toDouble(),
      subtotal: (json['subtotal'] as num).toDouble(),
      descuento: (json['descuento'] as num?)?.toDouble() ?? 0,
      ventaPorCaja: (json['venta_por_caja'] as int?) == 1,
      ventaPorLibra: (json['venta_por_libra'] as int?) == 1,
      unidadesPorCaja: json['unidades_por_caja'] != null
          ? (json['unidades_por_caja'] as num).toInt()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'venta_id': ventaId,
      'producto_id': productoId,
      'cantidad': cantidad,
      'precio_unitario': precioUnitario,
      'subtotal': subtotal,
      'descuento': descuento,
      'venta_por_caja': ventaPorCaja ? 1 : 0,
      'venta_por_libra': ventaPorLibra ? 1 : 0,
      'unidades_por_caja': unidadesPorCaja,
    };
  }
}
