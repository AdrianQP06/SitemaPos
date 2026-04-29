part of 'tienda_bloc.dart';

abstract class TiendaEvent extends Equatable {
  const TiendaEvent();

  @override
  List<Object?> get props => [];
}

class LoadTiendas extends TiendaEvent {
  const LoadTiendas();
}

class CreateTienda extends TiendaEvent {
  final String nombre;
  final String? codigo;

  const CreateTienda({required this.nombre, this.codigo});

  @override
  List<Object?> get props => [nombre, codigo];
}

class DeleteTienda extends TiendaEvent {
  final String id;

  const DeleteTienda(this.id);

  @override
  List<Object?> get props => [id];
}
