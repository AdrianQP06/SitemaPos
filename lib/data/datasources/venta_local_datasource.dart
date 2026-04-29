import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/database/index.dart';
import '../models/index.dart';

const _keyReceiptConfig = 'receipt_config';

/// Fuente de datos local para ventas (SQLite).
class VentaLocalDataSource {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  Future<List<VentaModel>> obtenerTodas({
    String? origenStock,
    String? origenTiendaId,
  }) async {
    final db = await _dbHelper.database;
    final where = <String>[];
    final whereArgs = <Object?>[];
    if (origenStock != null) {
      where.add('origen_stock = ?');
      whereArgs.add(origenStock);
    }
    if (origenTiendaId != null) {
      where.add('origen_tienda_id = ?');
      whereArgs.add(origenTiendaId);
    }
    final result = await db.query(
      'ventas',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'fecha DESC',
    );
    final ventas = <VentaModel>[];
    for (final e in result) {
      final detalles = await _obtenerDetalles(db, e['id'] as String);
      ventas.add(VentaModel.fromJson(e, detalles));
    }
    return ventas;
  }

  Future<List<VentaModel>> obtenerPorRangoFechas(
    DateTime inicio,
    DateTime fin, {
    String? origenStock,
    String? origenTiendaId,
  }) async {
    final db = await _dbHelper.database;
    final where = <String>['fecha >= ? AND fecha <= ?'];
    final whereArgs = <Object?>[
      inicio.toIso8601String(),
      fin.toIso8601String(),
    ];
    if (origenStock != null) {
      where.add('origen_stock = ?');
      whereArgs.add(origenStock);
    }
    if (origenTiendaId != null) {
      where.add('origen_tienda_id = ?');
      whereArgs.add(origenTiendaId);
    }
    final result = await db.query(
      'ventas',
      where: where.join(' AND '),
      whereArgs: whereArgs,
      orderBy: 'fecha DESC',
    );
    final ventas = <VentaModel>[];
    for (final e in result) {
      final detalles = await _obtenerDetalles(db, e['id'] as String);
      ventas.add(VentaModel.fromJson(e, detalles));
    }
    return ventas;
  }

  Future<VentaModel?> obtenerPorId(String id) async {
    final db = await _dbHelper.database;
    final result = await db.query('ventas', where: 'id = ?', whereArgs: [id]);
    if (result.isEmpty) return null;
    final detalles = await _obtenerDetalles(db, id);
    return VentaModel.fromJson(result.first, detalles);
  }

  Future<List<VentaDetalleModel>> _obtenerDetalles(
      Database db, String ventaId) async {
    final result = await db.rawQuery('''
      SELECT vd.*, p.nombre as nombre_producto, p.codigo as codigo_producto
      FROM venta_detalles vd
      LEFT JOIN productos p ON vd.producto_id = p.id
      WHERE vd.venta_id = ?
    ''', [ventaId]);
    return result.map((e) => VentaDetalleModel.fromJson(e)).toList();
  }

  Future<String> obtenerSiguienteNumeroVenta() async {
    final db = await _dbHelper.database;

    // Número máximo registrado en la BD.
    // Maneja tanto el formato antiguo "VTA-XXXXXX" (que CAST da 0)
    // como el nuevo formato numérico puro "1", "2", "500", etc.
    final result = await db.rawQuery(
      'SELECT COALESCE(MAX(CAST(numero_venta AS INTEGER)), 0) AS max_num '
      'FROM ventas',
    );
    final dbMax = (result.first['max_num'] as num?)?.toInt() ?? 0;

    // Número inicial configurado por el usuario en los ajustes del recibo.
    int configuredStart = 1;
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = prefs.getString(_keyReceiptConfig);
      if (json != null) {
        final map = jsonDecode(json) as Map<String, dynamic>;
        configuredStart =
            (map['numeroInicialVenta'] as num?)?.toInt() ?? 1;
      }
    } catch (_) {}

    // Usamos el mayor entre (dbMax + 1) y el número inicial configurado.
    final nextNum =
        dbMax >= configuredStart ? dbMax + 1 : configuredStart;
    return nextNum.toString();
  }

  /// Inserta la venta en una transacción atómica y descuenta el stock.
  /// Equivale a [insertarTransaccional] pero sin la lógica de tienda.
  Future<VentaModel> insertar(
      VentaModel venta, List<VentaDetalleModel> detalles) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.insert('ventas', venta.toJson());
      for (final d in detalles) {
        await txn.insert('venta_detalles', d.toJson());
        await txn.rawUpdate(
          'UPDATE productos '
          'SET stock_actual = COALESCE(stock_actual, 0) - ? '
          'WHERE id = ?',
          [d.cantidad, d.productoId],
        );
      }
    });
    return VentaModel(
      id: venta.id,
      numeroVenta: venta.numeroVenta,
      fecha: venta.fecha,
      total: venta.total,
      subtotal: venta.subtotal,
      descuento: venta.descuento,
      cliente: venta.cliente,
      vendedor: venta.vendedor,
      estado: venta.estado,
      notas: venta.notas,
      fechaCreacion: venta.fechaCreacion,
      detalles: detalles,
      tiendaId: venta.tiendaId,
      origenStock: venta.origenStock,
      origenTiendaId: venta.origenTiendaId,
      tipoVenta: venta.tipoVenta,
      metodoPago: venta.metodoPago,
    );
  }

  Future<VentaModel> insertarTransaccional(
    VentaModel venta,
    List<VentaDetalleModel> detalles,
  ) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.insert('ventas', venta.toJson());
      for (final d in detalles) {
        await txn.insert('venta_detalles', d.toJson());
        final stockEnTienda = venta.origenStock.name == 'tienda' ||
            (venta.origenStock.name != 'almacen' && venta.tiendaId != null);
        final tiendaStockId = venta.origenTiendaId ?? venta.tiendaId;
        if (stockEnTienda && tiendaStockId != null) {
          await txn.rawUpdate(
            '''
            UPDATE producto_stock_tienda
            SET cantidad = COALESCE(cantidad, 0) - ?,
                venta = COALESCE(venta, 0) + ?
            WHERE producto_id = ? AND tienda_id = ?
            ''',
            [d.cantidad, d.cantidad, d.productoId, tiendaStockId],
          );
        } else {
          await txn.rawUpdate(
            'UPDATE productos SET stock_actual = COALESCE(stock_actual, 0) - ? WHERE id = ?',
            [d.cantidad, d.productoId],
          );
        }
      }
    });

    return VentaModel(
      id: venta.id,
      numeroVenta: venta.numeroVenta,
      fecha: venta.fecha,
      total: venta.total,
      subtotal: venta.subtotal,
      descuento: venta.descuento,
      cliente: venta.cliente,
      vendedor: venta.vendedor,
      estado: venta.estado,
      notas: venta.notas,
      fechaCreacion: venta.fechaCreacion,
      detalles: detalles,
      tiendaId: venta.tiendaId,
      origenStock: venta.origenStock,
      origenTiendaId: venta.origenTiendaId,
      tipoVenta: venta.tipoVenta,
      metodoPago: venta.metodoPago,
    );
  }

  Future<VentaModel> actualizarCompleta(
    VentaModel venta,
    List<VentaDetalleModel> detalles,
  ) async {
    final db = await _dbHelper.database;
    final anteriores = await _obtenerDetalles(db, venta.id);
    final ventaRows =
        await db.query('ventas', where: 'id = ?', whereArgs: [venta.id], limit: 1);
    if (ventaRows.isEmpty) {
      throw Exception('Venta no encontrada para actualizar');
    }
    final ventaActual = ventaRows.first;
    final origenPrevio = (ventaActual['origen_stock'] as String?) ?? 'almacen';
    final tiendaIdPrevia = ventaActual['tienda_id'] as String?;
    final origenTiendaIdPrevio = ventaActual['origen_tienda_id'] as String?;
    final previoEnTienda = origenPrevio == 'tienda' ||
        (origenPrevio != 'almacen' && tiendaIdPrevia != null);
    final tiendaStockIdPrevio = origenTiendaIdPrevio ?? tiendaIdPrevia;

    final nuevoEnTienda = venta.origenStock.name == 'tienda' ||
        (venta.origenStock.name != 'almacen' && venta.tiendaId != null);
    final tiendaStockIdNuevo = venta.origenTiendaId ?? venta.tiendaId;

    await db.transaction((txn) async {
      // 1) Revertir stock del detalle anterior
      for (final d in anteriores) {
        if (previoEnTienda && tiendaStockIdPrevio != null) {
          await txn.rawUpdate(
            '''
            UPDATE producto_stock_tienda
            SET cantidad = COALESCE(cantidad, 0) + ?,
                venta = CASE
                  WHEN COALESCE(venta, 0) - ? < 0 THEN 0
                  ELSE COALESCE(venta, 0) - ?
                END
            WHERE producto_id = ? AND tienda_id = ?
            ''',
            [d.cantidad, d.cantidad, d.cantidad, d.productoId, tiendaStockIdPrevio],
          );
        } else {
          await txn.rawUpdate(
            'UPDATE productos SET stock_actual = COALESCE(stock_actual, 0) + ? WHERE id = ?',
            [d.cantidad, d.productoId],
          );
        }
      }

      // 2) Reemplazar detalles
      await txn.delete('venta_detalles', where: 'venta_id = ?', whereArgs: [venta.id]);
      for (final d in detalles) {
        await txn.insert('venta_detalles', d.toJson());
      }

      // 3) Aplicar nuevo descuento de stock
      for (final d in detalles) {
        if (nuevoEnTienda && tiendaStockIdNuevo != null) {
          await txn.rawUpdate(
            '''
            UPDATE producto_stock_tienda
            SET cantidad = COALESCE(cantidad, 0) - ?,
                venta = COALESCE(venta, 0) + ?
            WHERE producto_id = ? AND tienda_id = ?
            ''',
            [d.cantidad, d.cantidad, d.productoId, tiendaStockIdNuevo],
          );
        } else {
          await txn.rawUpdate(
            'UPDATE productos SET stock_actual = COALESCE(stock_actual, 0) - ? WHERE id = ?',
            [d.cantidad, d.productoId],
          );
        }
      }

      // 4) Actualizar cabecera de venta
      final data = venta.toJson()..remove('id');
      await txn.update('ventas', data, where: 'id = ?', whereArgs: [venta.id]);
    });

    return VentaModel(
      id: venta.id,
      numeroVenta: venta.numeroVenta,
      fecha: venta.fecha,
      total: venta.total,
      subtotal: venta.subtotal,
      descuento: venta.descuento,
      cliente: venta.cliente,
      vendedor: venta.vendedor,
      estado: venta.estado,
      notas: venta.notas,
      fechaCreacion: venta.fechaCreacion,
      detalles: detalles,
      tiendaId: venta.tiendaId,
      origenStock: venta.origenStock,
      origenTiendaId: venta.origenTiendaId,
      tipoVenta: venta.tipoVenta,
      metodoPago: venta.metodoPago,
      pagado: venta.pagado,
      vuelto: venta.vuelto,
    );
  }

  Future<void> eliminar(String id) async {
    final db = await _dbHelper.database;
    final detalles = await _obtenerDetalles(db, id);

    // Necesitamos saber de dónde salió el stock para revertir correctamente.
    final ventaRows =
        await db.query('ventas', where: 'id = ?', whereArgs: [id], limit: 1);
    final ventaRow = ventaRows.isEmpty ? null : ventaRows.first;
    final origenStock = (ventaRow?['origen_stock'] as String?) ?? 'almacen';
    final tiendaId = ventaRow?['tienda_id'] as String?;
    final origenTiendaId = ventaRow?['origen_tienda_id'] as String?;
    final stockEnTienda =
        origenStock == 'tienda' || (origenStock != 'almacen' && tiendaId != null);
    final tiendaStockId = origenTiendaId ?? tiendaId;

    await db.transaction((txn) async {
      for (final d in detalles) {
        if (stockEnTienda && tiendaStockId != null) {
          await txn.rawUpdate(
            '''
            UPDATE producto_stock_tienda
            SET cantidad = COALESCE(cantidad, 0) + ?,
                venta = CASE
                  WHEN COALESCE(venta, 0) - ? < 0 THEN 0
                  ELSE COALESCE(venta, 0) - ?
                END
            WHERE producto_id = ? AND tienda_id = ?
            ''',
            [d.cantidad, d.cantidad, d.cantidad, d.productoId, tiendaStockId],
          );
        } else {
          await txn.rawUpdate(
            'UPDATE productos SET stock_actual = COALESCE(stock_actual, 0) + ? WHERE id = ?',
            [d.cantidad, d.productoId],
          );
        }
      }
      await txn.delete('venta_detalles', where: 'venta_id = ?', whereArgs: [id]);
      await txn.delete('ventas', where: 'id = ?', whereArgs: [id]);
    });
  }
}
