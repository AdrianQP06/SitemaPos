import '../../domain/entities/index.dart';
import '../../domain/repositories/index.dart';
import '../datasources/index.dart';
import '../models/index.dart';

/// Implementación del repositorio de productos.
class ProductoRepositoryImpl implements ProductoRepository {
  final ProductoLocalDataSource _dataSource;

  ProductoRepositoryImpl(this._dataSource);

  @override
  Future<List<Producto>> obtenerTodos() async {
    return _dataSource.obtenerTodos();
  }

  @override
  Future<List<Producto>> obtenerTodosPorUbicacion({String? tiendaId}) async {
    return _dataSource.obtenerTodosPorUbicacion(tiendaId: tiendaId);
  }

  @override
  Future<List<Producto>> buscarPorNombre(String query) async {
    return _dataSource.buscarPorNombre(query);
  }

  @override
  Future<List<Producto>> buscarPorUbicacion(String query, {String? tiendaId}) async {
    return _dataSource.buscarPorUbicacion(query, tiendaId: tiendaId);
  }

  @override
  Future<List<Producto>> buscarPorCodigo(String codigo) async {
    return _dataSource.buscarPorCodigo(codigo);
  }

  @override
  Future<List<Producto>> obtenerConStockBajo() async {
    return _dataSource.obtenerConStockBajo();
  }

  @override
  Future<Producto?> obtenerPorId(String id) async {
    return _dataSource.obtenerPorId(id);
  }

  @override
  Future<Producto> crear(Producto producto) async {
    final model = ProductoModel.fromEntity(producto);
    return _dataSource.insertar(model);
  }

  @override
  Future<Producto> actualizar(Producto producto) async {
    final model = ProductoModel.fromEntity(producto);
    return _dataSource.actualizar(model);
  }

  @override
  Future<void> eliminar(String id) async {
    return _dataSource.eliminar(id);
  }

  @override
  Future<void> actualizarStock(String productoId, int cantidad) async {
    return _dataSource.actualizarStock(productoId, cantidad);
  }
}
