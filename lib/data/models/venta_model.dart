import '../../domain/entities/index.dart';

/// Modelo de datos para Venta.
class VentaModel extends Venta {
  const VentaModel({
    required super.id,
    required super.numeroVenta,
    required super.fecha,
    required super.total,
    required super.subtotal,
    super.descuento = 0,
    super.cliente,
    super.vendedor,
    super.estado = 'completada',
    super.notas,
    super.fechaCreacion,
    super.detalles,
    super.tiendaId,
    super.origenStock,
    super.origenTiendaId,
    super.tipoVenta = 'minorista',
    super.metodoPago = MetodoPago.cup,
    super.pagado,
    super.vuelto,
  });

  factory VentaModel.fromJson(Map<String, dynamic> json,
      [List<VentaDetalle>? detalles]) {
    return VentaModel(
      id: json['id'] as String,
      numeroVenta: json['numero_venta'] as String,
      fecha: DateTime.parse(json['fecha'] as String),
      total: (json['total'] as num).toDouble(),
      subtotal: (json['subtotal'] as num).toDouble(),
      descuento: (json['descuento'] as num?)?.toDouble() ?? 0,
      cliente: json['cliente'] as String?,
      vendedor: json['vendedor'] as String?,
      estado: json['estado'] as String? ?? 'completada',
      notas: json['notas'] as String?,
      fechaCreacion: json['fecha_creacion'] != null
          ? DateTime.parse(json['fecha_creacion'] as String)
          : null,
      detalles: detalles,
      tiendaId: json['tienda_id'] as String?,
      origenStock: (json['origen_stock'] as String?) == OrigenStock.tienda.name
          ? OrigenStock.tienda
          : OrigenStock.almacen,
      origenTiendaId: json['origen_tienda_id'] as String?,
      tipoVenta: json['tipo_venta'] as String? ?? 'minorista',
      metodoPago:
          MetodoPago.fromString(json['metodo_pago'] as String?),
      pagado: (json['pagado'] as num?)?.toDouble(),
      vuelto: (json['vuelto'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'numero_venta': numeroVenta,
      'fecha': fecha.toIso8601String(),
      'total': total,
      'subtotal': subtotal,
      'descuento': descuento,
      'cliente': cliente,
      'vendedor': vendedor,
      'estado': estado,
      'notas': notas,
      'fecha_creacion': fechaCreacion?.toIso8601String(),
      'tienda_id': tiendaId,
      'tipo_venta': tipoVenta,
      'metodo_pago': metodoPago.name,
      'origen_stock': origenStock.name,
      'origen_tienda_id': origenTiendaId,
      if (pagado != null) 'pagado': pagado,
      if (vuelto != null) 'vuelto': vuelto,
    };
  }
}
