part of 'dashboard_bloc.dart';

abstract class DashboardState extends Equatable {
  const DashboardState();

  @override
  List<Object?> get props => [];
}

class DashboardInitial extends DashboardState {}

class DashboardLoading extends DashboardState {}

class DashboardLoaded extends DashboardState {
  final int totalProductos;
  final int productosStockBajo;
  final double ventasHoy;
  /// Lista completa de productos con stock por debajo del mínimo.
  final List<Producto> productosStockBajoLista;

  const DashboardLoaded({
    required this.totalProductos,
    required this.productosStockBajo,
    required this.ventasHoy,
    required this.productosStockBajoLista,
  });

  @override
  List<Object?> get props =>
      [totalProductos, productosStockBajo, ventasHoy, productosStockBajoLista];
}

class DashboardError extends DashboardState {
  final String message;

  const DashboardError({required this.message});

  @override
  List<Object?> get props => [message];
}
