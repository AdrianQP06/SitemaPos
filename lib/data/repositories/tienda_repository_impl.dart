import '../../domain/entities/index.dart';
import '../../domain/repositories/tienda_repository.dart';
import '../datasources/tienda_local_datasource.dart';
import '../models/index.dart';

/// Implementación del repositorio de tiendas.
class TiendaRepositoryImpl implements TiendaRepository {
  final TiendaLocalDataSource _dataSource;

  TiendaRepositoryImpl(this._dataSource);

  @override
  Future<List<Tienda>> obtenerTodas() async {
    return _dataSource.obtenerTodas();
  }

  @override
  Future<Tienda?> obtenerPorId(String id) async {
    return _dataSource.obtenerPorId(id);
  }

  @override
  Future<Tienda> crear(Tienda tienda) async {
    final model = TiendaModel(id: tienda.id, nombre: tienda.nombre, codigo: tienda.codigo);
    return _dataSource.insertar(model);
  }

  @override
  Future<Tienda> actualizar(Tienda tienda) async {
    final model = TiendaModel(id: tienda.id, nombre: tienda.nombre, codigo: tienda.codigo);
    return _dataSource.actualizar(model);
  }

  @override
  Future<void> eliminar(String id) async {
    return _dataSource.eliminar(id);
  }

  @override
  Future<void> eliminarProductoDeTienda(String productoId, String tiendaId) async {
    return _dataSource.eliminarProductoDeTienda(productoId, tiendaId);
  }

  @override
  Future<void> agregarStockEnTienda(
    String productoId,
    String tiendaId,
    int cantidad,
  ) async {
    return _dataSource.ajustarStockEnTienda(productoId, tiendaId, cantidad);
  }
}
