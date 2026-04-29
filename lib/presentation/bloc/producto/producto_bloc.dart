import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injection.dart';
import '../../../data/datasources/sync_queue_datasource.dart';
import '../../../domain/entities/index.dart';
import '../../../domain/usecases/producto/index.dart';
import '../../../domain/usecases/tienda/index.dart';
import '../sync/sync_bloc.dart';

part 'producto_event.dart';
part 'producto_state.dart';

class ProductoBloc extends Bloc<ProductoEvent, ProductoState> {
  final GetProductosUseCase getProductosUseCase;
  final GetProductosPorUbicacionUseCase getProductosPorUbicacionUseCase;
  final SearchProductosUseCase searchProductosUseCase;
  final SearchProductosPorUbicacionUseCase searchProductosPorUbicacionUseCase;
  final CrearProductoUseCase crearProductoUseCase;
  final ActualizarProductoUseCase actualizarProductoUseCase;
  final EliminarProductoUseCase eliminarProductoUseCase;
  final EliminarProductoDeTiendaUseCase eliminarProductoDeTiendaUseCase;

  ProductoBloc({
    required this.getProductosUseCase,
    required this.getProductosPorUbicacionUseCase,
    required this.searchProductosUseCase,
    required this.searchProductosPorUbicacionUseCase,
    required this.crearProductoUseCase,
    required this.actualizarProductoUseCase,
    required this.eliminarProductoUseCase,
    required this.eliminarProductoDeTiendaUseCase,
  }) : super(ProductoInitial()) {
    on<LoadProductos>(_onLoadProductos);
    on<RefreshProductos>(_onRefreshProductos);
    on<SearchProductos>(_onSearchProductos);
    on<AddProducto>(_onAddProducto);
    on<UpdateProducto>(_onUpdateProducto);
    on<DeleteProducto>(_onDeleteProducto);
  }

  String _lastQuery = '';

  Future<void> _onLoadProductos(
      LoadProductos event, Emitter<ProductoState> emit) async {
    _lastQuery = '';
    final prev = state;
    if (prev is ProductoLoaded) {
      emit(prev.copyWith(
        tiendaId: event.tiendaId,
        soloActivos: event.soloActivos,
        query: '',
        isRefreshing: true,
      ));
    } else {
      emit(ProductoLoading());
    }
    try {
      var productos = event.tiendaId != null
          ? await getProductosPorUbicacionUseCase(tiendaId: event.tiendaId)
          : await getProductosUseCase();
      if (event.soloActivos) {
        productos = productos.where((p) => p.activo).toList();
      }
      emit(ProductoLoaded(
        productos: productos,
        tiendaId: event.tiendaId,
        soloActivos: event.soloActivos,
        query: '',
        isRefreshing: false,
      ));
    } catch (e) {
      emit(ProductoError(message: e.toString()));
    }
  }

  Future<void> _onRefreshProductos(
      RefreshProductos event, Emitter<ProductoState> emit) async {
    final prev = state;
    if (prev is! ProductoLoaded) {
      // Si aún no hay datos, caer en carga normal.
      add(const LoadProductos());
      return;
    }

    emit(prev.copyWith(isRefreshing: true));
    try {
      final tiendaId = prev.tiendaId;
      final soloActivos = prev.soloActivos;
      final query = _lastQuery.trim();

      List<Producto> productos;
      if (query.isEmpty) {
        productos = tiendaId != null
            ? await getProductosPorUbicacionUseCase(tiendaId: tiendaId)
            : await getProductosUseCase();
      } else {
        productos = tiendaId != null
            ? await searchProductosPorUbicacionUseCase(query, tiendaId: tiendaId)
            : await searchProductosUseCase(query);
      }

      if (soloActivos) {
        productos = productos.where((p) => p.activo).toList();
      }

      emit(prev.copyWith(
        productos: productos,
        query: query,
        isRefreshing: false,
      ));
    } catch (e) {
      emit(ProductoError(message: e.toString()));
    }
  }

  Future<void> _onSearchProductos(
      SearchProductos event, Emitter<ProductoState> emit) async {
    _lastQuery = event.query;
    final prev = state;
    if (prev is ProductoLoaded) {
      emit(prev.copyWith(
        query: event.query,
        isRefreshing: true,
      ));
    } else {
      emit(ProductoLoading());
    }
    try {
      var productos = event.tiendaId != null
          ? await searchProductosPorUbicacionUseCase(event.query, tiendaId: event.tiendaId)
          : await searchProductosUseCase(event.query);
      if (event.soloActivos) {
        productos = productos.where((p) => p.activo).toList();
      }
      emit(ProductoLoaded(
        productos: productos,
        tiendaId: event.tiendaId,
        soloActivos: event.soloActivos,
        query: event.query,
        isRefreshing: false,
      ));
    } catch (e) {
      emit(ProductoError(message: e.toString()));
    }
  }

  Future<void> _onAddProducto(
      AddProducto event, Emitter<ProductoState> emit) async {
    try {
      await crearProductoUseCase(event.producto);
      final state = this.state;
      add(LoadProductos(
        tiendaId: state is ProductoLoaded ? state.tiendaId : null,
        soloActivos: state is ProductoLoaded ? state.soloActivos : false,
      ));
      _encolarProductoCreado(event.producto);
    } catch (e) {
      emit(ProductoError(message: e.toString()));
    }
  }

  Future<void> _onUpdateProducto(
      UpdateProducto event, Emitter<ProductoState> emit) async {
    try {
      await actualizarProductoUseCase(event.producto);
      final state = this.state;
      add(LoadProductos(
        tiendaId: state is ProductoLoaded ? state.tiendaId : null,
        soloActivos: state is ProductoLoaded ? state.soloActivos : false,
      ));
      _encolarProductoActualizado(event.producto);
    } catch (e) {
      emit(ProductoError(message: e.toString()));
    }
  }

  Future<void> _onDeleteProducto(
      DeleteProducto event, Emitter<ProductoState> emit) async {
    try {
      if (event.tiendaId != null) {
        await eliminarProductoDeTiendaUseCase(event.id, event.tiendaId!);
      } else {
        await eliminarProductoUseCase(event.id);
      }
      final state = this.state;
      add(LoadProductos(
        tiendaId: state is ProductoLoaded ? state.tiendaId : null,
        soloActivos: state is ProductoLoaded ? state.soloActivos : false,
      ));
      _encolarProductoEliminado(event.id);
    } catch (e) {
      emit(ProductoError(message: e.toString()));
    }
  }

  void _encolarProductoCreado(Producto p) {
    try {
      final queue = sl<SyncQueueDatasource>();
      final syncBloc = sl<SyncBloc>();
      queue.encolarProductoCreado(p).then((_) {
        syncBloc.add(const DispatchPendingSync());
      }).catchError((Object e) {
        log('ProductoBloc._encolarProductoCreado: $e');
        return null;
      });
    } catch (e) {
      log('ProductoBloc._encolarProductoCreado (sl): $e');
    }
  }

  void _encolarProductoActualizado(Producto p) {
    try {
      final queue = sl<SyncQueueDatasource>();
      final syncBloc = sl<SyncBloc>();
      queue.encolarProductoActualizado(p).then((_) {
        syncBloc.add(const DispatchPendingSync());
      }).catchError((Object e) {
        log('ProductoBloc._encolarProductoActualizado: $e');
        return null;
      });
    } catch (e) {
      log('ProductoBloc._encolarProductoActualizado (sl): $e');
    }
  }

  void _encolarProductoEliminado(String id) {
    try {
      final queue = sl<SyncQueueDatasource>();
      final syncBloc = sl<SyncBloc>();
      queue.encolarProductoEliminado(id).then((_) {
        syncBloc.add(const DispatchPendingSync());
      }).catchError((Object e) {
        log('ProductoBloc._encolarProductoEliminado: $e');
        return null;
      });
    } catch (e) {
      log('ProductoBloc._encolarProductoEliminado (sl): $e');
    }
  }
}
