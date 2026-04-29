import 'package:sqflite/sqflite.dart';

import '../../core/database/index.dart';
import '../models/index.dart';

/// Fuente de datos local para tiendas (SQLite).
class TiendaLocalDataSource {
  final DatabaseHelper _dbHelper;

  TiendaLocalDataSource([DatabaseHelper? dbHelper])
      : _dbHelper = dbHelper ?? DatabaseHelper();

  Future<List<TiendaModel>> obtenerTodas() async {
    final db = await _dbHelper.database;
    final result = await db.query('tiendas', orderBy: 'nombre ASC');
    return result.map((e) => TiendaModel.fromJson(e)).toList();
  }

  Future<TiendaModel?> obtenerPorId(String id) async {
    final db = await _dbHelper.database;
    final result = await db.query('tiendas', where: 'id = ?', whereArgs: [id]);
    if (result.isEmpty) return null;
    return TiendaModel.fromJson(result.first);
  }

  Future<TiendaModel> insertar(TiendaModel tienda) async {
    final db = await _dbHelper.database;
    await db.insert('tiendas', tienda.toJson());
    return tienda;
  }

  Future<TiendaModel> actualizar(TiendaModel tienda) async {
    final db = await _dbHelper.database;
    await db.update(
      'tiendas',
      tienda.toJson(),
      where: 'id = ?',
      whereArgs: [tienda.id],
    );
    return tienda;
  }

  Future<void> eliminar(String id) async {
    final db = await _dbHelper.database;
    await db.delete('producto_stock_tienda', where: 'tienda_id = ?', whereArgs: [id]);
    await db.delete('tiendas', where: 'id = ?', whereArgs: [id]);
  }

  /// Quita un producto de una tienda (solo borra de producto_stock_tienda, no del almacén).
  Future<void> eliminarProductoDeTienda(String productoId, String tiendaId) async {
    final db = await _dbHelper.database;
    await db.delete(
      'producto_stock_tienda',
      where: 'producto_id = ? AND tienda_id = ?',
      whereArgs: [productoId, tiendaId],
    );
  }

  /// Obtiene el stock de un producto en una tienda.
  Future<int> obtenerStockEnTienda(String productoId, String tiendaId) async {
    final db = await _dbHelper.database;
    final result = await db.query(
      'producto_stock_tienda',
      where: 'producto_id = ? AND tienda_id = ?',
      whereArgs: [productoId, tiendaId],
    );
    if (result.isEmpty) return 0;
    return (result.first['cantidad'] as num?)?.toInt() ?? 0;
  }

  /// Actualiza o inserta el stock de un producto en una tienda.
  Future<void> actualizarStockEnTienda(
    String productoId,
    String tiendaId,
    int cantidad,
  ) async {
    final db = await _dbHelper.database;
    await db.insert(
      'producto_stock_tienda',
      {
        'producto_id': productoId,
        'tienda_id': tiendaId,
        'cantidad': cantidad,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Ajusta el stock (suma o resta) en una tienda.
  Future<void> ajustarStockEnTienda(
    String productoId,
    String tiendaId,
    int delta,
  ) async {
    final actual = await obtenerStockEnTienda(productoId, tiendaId);
    await actualizarStockEnTienda(productoId, tiendaId, actual + delta);
  }

}
