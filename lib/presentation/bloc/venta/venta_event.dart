part of 'venta_bloc.dart';

abstract class VentaEvent extends Equatable {
  const VentaEvent();

  @override
  List<Object?> get props => [];
}

class LoadVentas extends VentaEvent {
  final OrigenStock? origenStock;
  final String? origenTiendaId;

  const LoadVentas({
    this.origenStock,
    this.origenTiendaId,
  });

  @override
  List<Object?> get props => [origenStock, origenTiendaId];
}

class LoadVentasPorFecha extends VentaEvent {
  final DateTime inicio;
  final DateTime fin;
  final OrigenStock? origenStock;
  final String? origenTiendaId;

  const LoadVentasPorFecha({
    required this.inicio,
    required this.fin,
    this.origenStock,
    this.origenTiendaId,
  });

  @override
  List<Object?> get props => [inicio, fin, origenStock, origenTiendaId];
}

/// Evento interno: persistir la venta ya construida (cabecera + detalles).
class CreateVenta extends VentaEvent {
  final Venta venta;
  final List<VentaDetalle> detalles;

  const CreateVenta({required this.venta, required this.detalles});

  @override
  List<Object?> get props => [venta, detalles];
}

/// Evento de alto nivel: el BLoC obtiene el número correlativo, construye la
/// venta y la persiste en una sola operación, sin lógica en la UI.
class ConfirmarVenta extends VentaEvent {
  final List<VentaDetalle> items;
  final double total;
  final String? cliente;
  final OrigenStock origenStock;
  final String? tiendaId;
  final String? origenTiendaId;
  final MetodoPago metodoPago;
  /// Solo aplica a [MetodoPago.owner]. Valores esperados: 'OSMAR' | 'ALEX'.
  final String? owner;
  /// Para consumo de dueños: usar precio costo local (requiere autorización).
  final bool ownerUseCostPrice;
  /// Para consumo de dueños: marcar como pago pendiente.
  final bool ownerPendingPayment;
  /// Monto entregado por el cliente, en centavos (p. ej. 250 CUP → 25000).
  final int paidCents;
  /// Vuelto entregado al cliente, en centavos (0 para transferencias).
  final int changeCents;

  const ConfirmarVenta({
    required this.items,
    required this.total,
    this.cliente,
    this.origenStock = OrigenStock.almacen,
    this.tiendaId,
    this.origenTiendaId,
    this.metodoPago = MetodoPago.cup,
    this.owner,
    this.ownerUseCostPrice = false,
    this.ownerPendingPayment = false,
    this.paidCents = 0,
    this.changeCents = 0,
  });

  @override
  List<Object?> get props => [
        items,
        total,
        cliente,
        origenStock,
        tiendaId,
        origenTiendaId,
        metodoPago,
        owner,
        ownerUseCostPrice,
        ownerPendingPayment,
        paidCents,
        changeCents,
      ];
}

class UpdateVentaCompleta extends VentaEvent {
  final Venta venta;
  final List<VentaDetalle> detalles;

  const UpdateVentaCompleta({
    required this.venta,
    required this.detalles,
  });

  @override
  List<Object?> get props => [venta, detalles];
}

class DeleteVenta extends VentaEvent {
  final String id;

  const DeleteVenta(this.id);

  @override
  List<Object?> get props => [id];
}
