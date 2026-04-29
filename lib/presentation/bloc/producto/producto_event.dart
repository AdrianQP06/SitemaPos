part of 'producto_bloc.dart';

abstract class ProductoEvent extends Equatable {
  const ProductoEvent();

  @override
  List<Object?> get props => [];
}

class LoadProductos extends ProductoEvent {
  /// null = almacén central, id = tienda
  final String? tiendaId;
  /// Solo productos activos (p. ej. pantalla de venta). El inventario usa `false`.
  final bool soloActivos;

  const LoadProductos({this.tiendaId, this.soloActivos = false});

  @override
  List<Object?> get props => [tiendaId, soloActivos];
}

/// Refresca el listado actual sin “reiniciar” la UI.
/// Respeta el último filtro/búsqueda aplicado en el BLoC.
class RefreshProductos extends ProductoEvent {
  const RefreshProductos();
}

class SearchProductos extends ProductoEvent {
  final String query;
  /// null = almacén central, id = tienda
  final String? tiendaId;
  final bool soloActivos;

  const SearchProductos(this.query, {this.tiendaId, this.soloActivos = false});

  @override
  List<Object?> get props => [query, tiendaId, soloActivos];
}

class AddProducto extends ProductoEvent {
  final Producto producto;

  const AddProducto(this.producto);

  @override
  List<Object?> get props => [producto];
}

class UpdateProducto extends ProductoEvent {
  final Producto producto;

  const UpdateProducto(this.producto);

  @override
  List<Object?> get props => [producto];
}

class DeleteProducto extends ProductoEvent {
  final String id;
  /// null = eliminar del almacén; con valor = quitar solo de esa tienda
  final String? tiendaId;

  const DeleteProducto(this.id, {this.tiendaId});

  @override
  List<Object?> get props => [id, tiendaId];
}
