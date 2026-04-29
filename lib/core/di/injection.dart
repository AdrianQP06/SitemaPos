import 'package:get_it/get_it.dart';

import '../../core/database/database_helper.dart';
import '../../core/services/index.dart';
import '../../data/datasources/index.dart';
import '../../data/repositories/index.dart';
import '../../domain/repositories/index.dart';
import '../../domain/usecases/index.dart';
import '../../presentation/bloc/sync/sync_bloc.dart';

final sl = GetIt.instance;

Future<void> init() async {
  // ──────────────────────────────────────────────────────────────────────────
  // Servicios locales
  // ──────────────────────────────────────────────────────────────────────────
  sl.registerLazySingleton<UbicacionService>(() => UbicacionService());
  sl.registerLazySingleton<ConfiguracionOperativaService>(
    () => ConfiguracionOperativaService(),
  );
  sl.registerLazySingleton<ImpresoraService>(() => ImpresoraService());
  sl.registerLazySingleton<ReceiptService>(() => ReceiptService());
  sl.registerLazySingleton<SeguridadService>(() => SeguridadService());

  // ──────────────────────────────────────────────────────────────────────────
  // Servicios de sincronización online
  // ──────────────────────────────────────────────────────────────────────────
  sl.registerLazySingleton<ConnectivityService>(() => ConnectivityService());
  sl.registerLazySingleton<ApiService>(() => ApiService());

  // ──────────────────────────────────────────────────────────────────────────
  // Datasources
  // ──────────────────────────────────────────────────────────────────────────
  sl.registerLazySingleton(() => ProductoLocalDataSource());
  sl.registerLazySingleton(() => VentaLocalDataSource());
  sl.registerLazySingleton(() => TiendaLocalDataSource());
  sl.registerLazySingleton(() => SyncQueueDatasource(DatabaseHelper()));

  // ──────────────────────────────────────────────────────────────────────────
  // Repositorios
  // ──────────────────────────────────────────────────────────────────────────
  sl.registerLazySingleton<ProductoRepository>(
    () => ProductoRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<VentaRepository>(
    () => VentaRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<TiendaRepository>(
    () => TiendaRepositoryImpl(sl()),
  );

  // ──────────────────────────────────────────────────────────────────────────
  // Casos de uso — Productos
  // ──────────────────────────────────────────────────────────────────────────
  sl.registerLazySingleton(() => GetProductosUseCase(sl()));
  sl.registerLazySingleton(() => SearchProductosUseCase(sl()));
  sl.registerLazySingleton(() => CrearProductoUseCase(sl()));
  sl.registerLazySingleton(() => ActualizarProductoUseCase(sl()));
  sl.registerLazySingleton(() => EliminarProductoUseCase(sl()));
  sl.registerLazySingleton(() => GetProductosPorUbicacionUseCase(sl()));
  sl.registerLazySingleton(() => SearchProductosPorUbicacionUseCase(sl()));

  // ──────────────────────────────────────────────────────────────────────────
  // Casos de uso — Tiendas
  // ──────────────────────────────────────────────────────────────────────────
  sl.registerLazySingleton(() => GetTiendasUseCase(sl()));
  sl.registerLazySingleton(() => CrearTiendaUseCase(sl()));
  sl.registerLazySingleton(() => EliminarTiendaUseCase(sl()));
  sl.registerLazySingleton(() => EliminarProductoDeTiendaUseCase(sl()));

  // ──────────────────────────────────────────────────────────────────────────
  // Casos de uso — Ventas
  // ──────────────────────────────────────────────────────────────────────────
  sl.registerLazySingleton(() => GetVentasUseCase(sl()));
  sl.registerLazySingleton(() => GetVentasPorFechaUseCase(sl()));
  sl.registerLazySingleton(() => GetSiguienteNumeroVentaUseCase(sl()));
  sl.registerLazySingleton(() => CrearVentaUseCase(sl()));
  sl.registerLazySingleton(() => ActualizarVentaUseCase(sl()));
  sl.registerLazySingleton(() => EliminarVentaUseCase(sl()));

  // ──────────────────────────────────────────────────────────────────────────
  // SyncBloc (singleton para que todos los BLoCs puedan encolarse)
  // ──────────────────────────────────────────────────────────────────────────
  sl.registerLazySingleton<SyncBloc>(() => SyncBloc(
        queue: sl<SyncQueueDatasource>(),
        api: sl<ApiService>(),
        connectivity: sl<ConnectivityService>(),
      ));
}
