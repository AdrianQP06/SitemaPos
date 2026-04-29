part of 'venta_bloc.dart';

abstract class VentaState extends Equatable {
  const VentaState();

  @override
  List<Object?> get props => [];
}

class VentaInitial extends VentaState {}

class VentaLoading extends VentaState {}

class VentaLoaded extends VentaState {
  final List<Venta> ventas;

  const VentaLoaded({required this.ventas});

  @override
  List<Object?> get props => [ventas];
}

class VentaCreada extends VentaState {
  final Venta venta;

  const VentaCreada({required this.venta});

  @override
  List<Object?> get props => [venta];
}

class VentaEliminada extends VentaState {}

class VentaError extends VentaState {
  final String message;

  const VentaError({required this.message});

  @override
  List<Object?> get props => [message];
}
