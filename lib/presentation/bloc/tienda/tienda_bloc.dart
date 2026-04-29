import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/index.dart';
import '../../../domain/usecases/tienda/index.dart';

part 'tienda_event.dart';
part 'tienda_state.dart';

class TiendaBloc extends Bloc<TiendaEvent, TiendaState> {
  final GetTiendasUseCase getTiendasUseCase;
  final CrearTiendaUseCase crearTiendaUseCase;
  final EliminarTiendaUseCase eliminarTiendaUseCase;

  TiendaBloc({
    required this.getTiendasUseCase,
    required this.crearTiendaUseCase,
    required this.eliminarTiendaUseCase,
  }) : super(TiendaInitial()) {
    on<LoadTiendas>(_onLoadTiendas);
    on<CreateTienda>(_onCreateTienda);
    on<DeleteTienda>(_onDeleteTienda);
  }

  Future<void> _onLoadTiendas(
      LoadTiendas event, Emitter<TiendaState> emit) async {
    emit(TiendaLoading());
    try {
      final tiendas = await getTiendasUseCase();
      emit(TiendaLoaded(tiendas: tiendas));
    } catch (e) {
      emit(TiendaError(message: e.toString()));
    }
  }

  Future<void> _onCreateTienda(
      CreateTienda event, Emitter<TiendaState> emit) async {
    final prevState = state;
    try {
      await crearTiendaUseCase(nombre: event.nombre, codigo: event.codigo);
      final tiendas = await getTiendasUseCase();
      emit(TiendaLoaded(tiendas: tiendas));
    } catch (e) {
      emit(TiendaError(message: e.toString()));
      if (prevState is TiendaLoaded) emit(prevState);
    }
  }

  Future<void> _onDeleteTienda(
      DeleteTienda event, Emitter<TiendaState> emit) async {
    final prevState = state;
    try {
      await eliminarTiendaUseCase(event.id);
      final tiendas = await getTiendasUseCase();
      emit(TiendaLoaded(tiendas: tiendas));
    } catch (e) {
      emit(TiendaError(message: e.toString()));
      if (prevState is TiendaLoaded) emit(prevState);
    }
  }
}
