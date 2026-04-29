part of 'producto_bloc.dart';

abstract class ProductoState extends Equatable {
  const ProductoState();

  @override
  List<Object?> get props => [];
}

class ProductoInitial extends ProductoState {}

class ProductoLoading extends ProductoState {}

class ProductoLoaded extends ProductoState {
  final List<Producto> productos;
  /// null = almacén central, id = tienda seleccionada
  final String? tiendaId;
  /// Coincide con el último [LoadProductos]/[SearchProductos] (p. ej. ventas = true).
  final bool soloActivos;
  /// Query actual de búsqueda (vacío = sin filtro).
  final String query;
  /// Indica refresh/búsqueda en curso sin desmontar el listado.
  final bool isRefreshing;

  const ProductoLoaded({
    required this.productos,
    this.tiendaId,
    this.soloActivos = false,
    this.query = '',
    this.isRefreshing = false,
  });

  ProductoLoaded copyWith({
    List<Producto>? productos,
    String? tiendaId,
    bool? soloActivos,
    String? query,
    bool? isRefreshing,
  }) {
    return ProductoLoaded(
      productos: productos ?? this.productos,
      tiendaId: tiendaId ?? this.tiendaId,
      soloActivos: soloActivos ?? this.soloActivos,
      query: query ?? this.query,
      isRefreshing: isRefreshing ?? this.isRefreshing,
    );
  }

  @override
  List<Object?> get props => [productos, tiendaId, soloActivos, query, isRefreshing];
}

class ProductoError extends ProductoState {
  final String message;

  const ProductoError({required this.message});

  @override
  List<Object?> get props => [message];
}
