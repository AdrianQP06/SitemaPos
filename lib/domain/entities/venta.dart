import 'package:equatable/equatable.dart';
import 'venta_detalle.dart';

enum OrigenStock { almacen, tienda }

/// Método de cobro utilizado en la venta.
enum MetodoPago {
  cup,
  transferencia,
  owner;

  String get label => switch (this) {
        MetodoPago.cup => 'Efectivo CUP',
        MetodoPago.transferencia => 'Transferencia',
        MetodoPago.owner => 'Consumo de dueños',
      };

  static MetodoPago fromString(String? s) => switch (s) {
        'transferencia' => MetodoPago.transferencia,
        'owner' => MetodoPago.owner,
        _ => MetodoPago.cup,
      };
}

/// Entidad de dominio que representa una venta.
class Venta extends Equatable {
  final String id;
  final String numeroVenta;
  final DateTime fecha;
  final double total;
  final double subtotal;
  final double descuento;
  final String? cliente;
  final String? vendedor;
  final String estado;
  final String? notas;
  final DateTime? fechaCreacion;
  final List<VentaDetalle>? detalles;
  /// null = venta desde almacén; id de tienda = venta desde oficina
  final String? tiendaId;
  final OrigenStock origenStock;
  final String? origenTiendaId;
  /// 'minorista' (por unidad) | 'mayorista' (por caja)
  final String tipoVenta;
  /// Método de cobro utilizado.
  final MetodoPago metodoPago;
  /// Cantidad que pagó el cliente (en la misma moneda que total).
  final double? pagado;
  /// Cambio/vuelto devuelto al cliente (total - pagado).
  final double? vuelto;

  const Venta({
    required this.id,
    required this.numeroVenta,
    required this.fecha,
    required this.total,
    required this.subtotal,
    this.descuento = 0,
    this.cliente,
    this.vendedor,
    this.estado = 'completada',
    this.notas,
    this.fechaCreacion,
    this.detalles,
    this.tiendaId,
    this.origenStock = OrigenStock.almacen,
    this.origenTiendaId,
    this.tipoVenta = 'minorista',
    this.metodoPago = MetodoPago.cup,
    this.pagado,
    this.vuelto,
  });

  @override
  List<Object?> get props => [
        id,
        numeroVenta,
        fecha,
        total,
        origenStock,
        origenTiendaId,
        tipoVenta,
        metodoPago,
        pagado,
        vuelto,
      ];
}
