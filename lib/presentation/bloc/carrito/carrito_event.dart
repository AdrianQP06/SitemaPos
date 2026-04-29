part of 'carrito_bloc.dart';

abstract class CarritoEvent extends Equatable {
  const CarritoEvent();

  @override
  List<Object?> get props => [];
}

class AgregarAlCarrito extends CarritoEvent {
  final Producto producto;
  final int cantidad;
  /// Si true, cantidad es en cajas.
  final bool ventaPorCaja;
  /// Si true, cantidad es en libras.
  final bool ventaPorLibra;

  const AgregarAlCarrito({
    required this.producto,
    this.cantidad = 1,
    this.ventaPorCaja = false,
    this.ventaPorLibra = false,
  });

  @override
  List<Object?> get props => [producto, cantidad, ventaPorCaja, ventaPorLibra];
}

class QuitarDelCarrito extends CarritoEvent {
  final String productoId;

  const QuitarDelCarrito(this.productoId);

  @override
  List<Object?> get props => [productoId];
}

class ActualizarCantidad extends CarritoEvent {
  final String productoId;
  final int cantidad;
  /// Si true, cantidad es en cajas.
  final bool ventaPorCaja;
  /// Si true, cantidad es en libras.
  final bool ventaPorLibra;

  const ActualizarCantidad({
    required this.productoId,
    required this.cantidad,
    this.ventaPorCaja = false,
    this.ventaPorLibra = false,
  });

  @override
  List<Object?> get props => [productoId, cantidad, ventaPorCaja, ventaPorLibra];
}

class LimpiarCarrito extends CarritoEvent {}
