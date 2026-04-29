import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/index.dart';
import '../../../domain/usecases/producto/index.dart';
import '../../../domain/usecases/venta/index.dart';

part 'dashboard_event.dart';
part 'dashboard_state.dart';

class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  final GetProductosUseCase getProductosUseCase;
  final GetVentasPorFechaUseCase getVentasPorFechaUseCase;

  DashboardBloc({
    required this.getProductosUseCase,
    required this.getVentasPorFechaUseCase,
  }) : super(DashboardInitial()) {
    on<LoadDashboard>(_onLoadDashboard);
  }

  Future<void> _onLoadDashboard(
      LoadDashboard event, Emitter<DashboardState> emit) async {
    emit(DashboardLoading());
    try {
      final productos = await getProductosUseCase();
      final hoy = DateTime.now();
      final inicioHoy = DateTime(hoy.year, hoy.month, hoy.day);
      final finHoy = DateTime(hoy.year, hoy.month, hoy.day, 23, 59, 59);
      final ventasHoy = await getVentasPorFechaUseCase(inicioHoy, finHoy);

      final bajos = productos.where((p) => p.tieneStockBajo).toList();
      emit(DashboardLoaded(
        totalProductos: productos.length,
        productosStockBajo: bajos.length,
        ventasHoy: ventasHoy.fold<double>(0, (sum, v) => sum + v.total),
        productosStockBajoLista: bajos,
      ));
    } catch (e) {
      emit(DashboardError(message: e.toString()));
    }
  }
}
