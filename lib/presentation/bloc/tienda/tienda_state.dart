part of 'tienda_bloc.dart';

abstract class TiendaState extends Equatable {
  const TiendaState();

  @override
  List<Object?> get props => [];
}

class TiendaInitial extends TiendaState {}

class TiendaLoading extends TiendaState {}

class TiendaLoaded extends TiendaState {
  final List<Tienda> tiendas;

  const TiendaLoaded({required this.tiendas});

  @override
  List<Object?> get props => [tiendas];
}

class TiendaError extends TiendaState {
  final String message;

  const TiendaError({required this.message});

  @override
  List<Object?> get props => [message];
}
