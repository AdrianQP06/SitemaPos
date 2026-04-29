import '../../core/database/index.dart';
import '../models/index.dart';

/// Fuente de datos local para productos (SQLite).
class ProductoLocalDataSource {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  /// Obtiene todos los productos del almacén central (activos e inactivos).
  /// La pantalla de ventas filtra por `activo` en el BLoC; el inventario muestra todos.
  Future<List<ProductoModel>> obtenerTodos() async {
    final db = await _dbHelper.database;
    final result = await db.query(
      'productos',
      orderBy: 'nombre ASC',
    );
    return result.map((e) => ProductoModel.fromJson(e)).toList();
  }

  /// Obtiene productos por ubicación.
  /// [tiendaId] null = almacén central (todos los productos).
  /// [tiendaId] con valor = solo productos que han sido pasados a esa tienda.
  Future<List<ProductoModel>> obtenerTodosPorUbicacion({String? tiendaId}) async {
    final db = await _dbHelper.database;
    if (tiendaId == null) {
      return obtenerTodos();
    }
    final result = await db.rawQuery('''
      SELECT p.id, p.codigo, p.nombre, p.descripcion, p.supplier_id, p.precio_venta,
        p.unidad, p.activo, p.fecha_creacion, p.fecha_actualizacion,
        p.unidades_por_caja, p.precio_caja, p.precio_usd, p.imagen_path, p.costo_cup,
        p.stock_minimo,
        COALESCE(st.inicio, 0) as inicio,
        COALESCE(st.entrada, 0) as entrada,
        COALESCE(st.merma, 0) as merma,
        COALESCE(st.venta, 0) as venta,
        st.cantidad as stock_actual
      FROM productos p
      INNER JOIN producto_stock_tienda st
        ON p.id = st.producto_id AND st.tienda_id = ?
      ORDER BY p.nombre ASC
    ''', [tiendaId]);
    return result.map((e) => ProductoModel.fromJson(e)).toList();
  }

  Future<List<ProductoModel>> buscarPorUbicacion(String query, {String? tiendaId}) async {
    final db = await _dbHelper.database;
    if (tiendaId == null) {
      return buscarPorNombre(query);
    }
    final result = await db.rawQuery('''
      SELECT p.id, p.codigo, p.nombre, p.descripcion, p.supplier_id, p.precio_venta,
        p.unidad, p.activo, p.fecha_creacion, p.fecha_actualizacion,
        p.unidades_por_caja, p.precio_caja, p.precio_usd, p.imagen_path, p.costo_cup,
        p.stock_minimo,
        COALESCE(st.inicio, 0) as inicio,
        COALESCE(st.entrada, 0) as entrada,
        COALESCE(st.merma, 0) as merma,
        COALESCE(st.venta, 0) as venta,
        st.cantidad as stock_actual
      FROM productos p
      INNER JOIN producto_stock_tienda st
        ON p.id = st.producto_id AND st.tienda_id = ?
      WHERE (p.nombre LIKE ? OR p.codigo LIKE ?)
      ORDER BY p.nombre ASC
    ''', [tiendaId, '%$query%', '%$query%']);
    return result.map((e) => ProductoModel.fromJson(e)).toList();
  }

  /// Busca por nombre o código en el almacén central (incluye inactivos).
  Future<List<ProductoModel>> buscarPorNombre(String query) async {
    final db = await _dbHelper.database;
    final result = await db.query(
      'productos',
      where: '(nombre LIKE ? OR codigo LIKE ?)',
      whereArgs: ['%$query%', '%$query%'],
      orderBy: 'nombre ASC',
    );
    return result.map((e) => ProductoModel.fromJson(e)).toList();
  }

  Future<List<ProductoModel>> buscarPorCodigo(String codigo) async {
    final db = await _dbHelper.database;
    final result = await db.query(
      'productos',
      where: 'codigo = ?',
      whereArgs: [codigo],
    );
    return result.map((e) => ProductoModel.fromJson(e)).toList();
  }

  Future<List<ProductoModel>> obtenerConStockBajo() async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery('''
      SELECT * FROM productos 
      WHERE stock_actual <= stock_minimo AND stock_minimo > 0 AND activo = 1
      ORDER BY stock_actual ASC
    ''');
    return result.map((e) => ProductoModel.fromJson(e)).toList();
  }

  Future<ProductoModel?> obtenerPorId(String id) async {
    final db = await _dbHelper.database;
    final result = await db.query('productos', where: 'id = ?', whereArgs: [id]);
    if (result.isEmpty) return null;
    return ProductoModel.fromJson(result.first);
  }

  Future<ProductoModel> insertar(ProductoModel producto) async {
    final db = await _dbHelper.database;
    final now = DateTime.now().toIso8601String();
    final data = producto.toJson()
      ..['fecha_creacion'] = now
      ..['fecha_actualizacion'] = now;
    await db.insert('productos', data);
    return ProductoModel.fromJson({...data, 'fecha_creacion': now});
  }

  Future<ProductoModel> actualizar(ProductoModel producto) async {
    final db = await _dbHelper.database;
    final data = producto.toJson()
      ..['fecha_actualizacion'] = DateTime.now().toIso8601String();
    await db.update(
      'productos',
      data,
      where: 'id = ?',
      whereArgs: [producto.id],
    );
    return producto;
  }

  Future<void> eliminar(String id) async {
    final db = await _dbHelper.database;
    await db.delete('productos', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> actualizarStock(String productoId, int cantidad) async {
    final db = await _dbHelper.database;
    await db.rawUpdate(
      'UPDATE productos SET stock_actual = COALESCE(stock_actual, 0) + ? WHERE id = ?',
      [cantidad, productoId],
    );
  }
}
