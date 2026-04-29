part of 'carrito_bloc.dart';

abstract class CarritoState extends Equatable {
  const CarritoState();

  @override
  List<Object?> get props => [];
}

class CarritoEmpty extends CarritoState {}

class CarritoLoaded extends CarritoState {
  final List<VentaDetalle> items;

  /// Snapshot de los productos agregados, para mostrar imágenes en la UI.
  final Map<String, Producto> productos;

  const CarritoLoaded({required this.items, required this.productos});

  double get subtotal =>
      items.fold<double>(0, (sum, i) => sum + i.subtotal);
  double get total => subtotal;
  int get totalCantidad => items.fold<int>(0, (sum, i) => sum + i.cantidad);

  String? imagenPath(String productoId) => productos[productoId]?.imagenPath;

  @override
  List<Object?> get props => [items];
}
