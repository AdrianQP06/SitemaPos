import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../core/config/app_config.dart';
import '../../core/database/database_helper.dart';
import '../../domain/entities/index.dart';

/// Une objetos anidados típicos (`product`, `data`) para leer `active` donde venga.
Map<String, dynamic> _mergedServerProductMap(Map<String, dynamic> sp) {
  final merged = Map<String, dynamic>.from(sp);
  for (final nest in ['product', 'data', 'attributes']) {
    final v = sp[nest];
    if (v is Map) {
      merged.addAll(Map<String, dynamic>.from(v));
    }
  }
  return merged;
}

/// Interpreta si el producto está activo en el catálogo del servidor.
/// Devuelve [null] si no hay dato fiable (no se sobrescribe `activo` local al actualizar).
bool? _serverProductActiveFromPayload(Map<String, dynamic> sp) {
  bool? fromMap(Map<String, dynamic> m) {
    if (m['inactive'] == true) return false;
    if (m['archived'] == true) return false;
    final del = m['deletedAt'] ?? m['deleted_at'];
    if (del != null && '$del'.trim().isNotEmpty) return false;

    final status = m['status'] ?? m['state'];
    if (status is String) {
      final s = status.toLowerCase().trim();
      if (const {'inactive', 'archived', 'disabled', 'draft'}.contains(s)) {
        return false;
      }
      if (const {'active', 'published', 'enabled'}.contains(s)) return true;
    }

    for (final k in ['active', 'isActive', 'is_active', 'enabled']) {
      if (!m.containsKey(k)) continue;
      final coerced = _coerceJsonToBoolNullable(m[k]);
      if (coerced != null) return coerced;
    }
    return null;
  }

  return fromMap(_mergedServerProductMap(sp));
}

bool? _coerceJsonToBoolNullable(dynamic v) {
  if (v == null) return null;
  if (v is bool) return v;
  if (v is int) return v != 0;
  if (v is num) return v != 0;
  if (v is String) {
    final s = v.trim().toLowerCase();
    if (s == 'true' || s == '1' || s == 'yes' || s == 'si' || s == 'sí' || s == 'active') {
      return true;
    }
    if (s == 'false' ||
        s == '0' ||
        s == 'no' ||
        s == 'inactive' ||
        s == 'inactivo' ||
        s == 'disabled') {
      return false;
    }
  }
  return null;
}

/// Gestiona la cola de sincronización offline→servidor y el mapeo de IDs.
class SyncQueueDatasource {
  final DatabaseHelper _dbHelper;
  const SyncQueueDatasource(this._dbHelper);

  // ────────────────────────────────────────────────────────────────────
  // Encolar eventos de venta
  // ────────────────────────────────────────────────────────────────────

  /// Inserta los tres eventos de una venta completa en la cola.
  /// Todos deben ir en el mismo POST batch al servidor.
  Future<void> encolarVenta(
    Venta venta,
    List<VentaDetalle> detalles, {
    required int paidCents,
    required int changeCents,
  }) async {
    final db = await _dbHelper.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final nowIso = DateTime.now().toIso8601String();
    const uuid = Uuid();

    await db.transaction((txn) async {
      // 1. SALE_CREATED
      final evSaleCreated = SyncEvent(
        id: uuid.v4(),
        tipo: SyncEventTipo.saleCreated,
        payload: {
          'saleId': venta.id,
          if (venta.cliente != null) 'customerId': venta.cliente,
        },
        tsCliente: now,
        createdAt: nowIso,
      );
      await txn.insert('sync_queue', evSaleCreated.toJson());

      // 2. PRODUCT_ADDED_TO_CART × N
      for (final d in detalles) {
        final mapeo = await _obtenerMapeoTxn(txn, d.productoId);
        final serverProductId = mapeo?['server_id'];
        // Usar el server_sku (el SKU real del catálogo remoto) cuando esté
        // disponible. Así el servidor puede identificar el producto aunque
        // el codigo local sea un UUID o el nombre del producto.
        final skuEfectivo = mapeo?['server_sku'] ?? d.codigoProducto ?? '';
        final ev = SyncEvent(
          id: uuid.v4(),
          tipo: SyncEventTipo.productAddedToCart,
          payload: {
            'saleId': venta.id,
            'sku': skuEfectivo,
            'localProductId': d.productoId,
            if (serverProductId != null) 'productId': serverProductId,
            'quantity': d.cantidad,
            'unitPriceCents': (d.precioUnitario * 100).round(),
          },
          tsCliente: now + 1,
          createdAt: nowIso,
        );
        await txn.insert('sync_queue', ev.toJson());
      }

      // 3. SALE_COMPLETED
      final evSaleCompleted = SyncEvent(
        id: uuid.v4(),
        tipo: SyncEventTipo.saleCompleted,
        payload: {
          'saleId': venta.id,
          'paymentMethod': venta.metodoPago.name,
          'paidCents': paidCents,
          'changeCents': changeCents,
        },
        tsCliente: now + 2,
        createdAt: nowIso,
      );
      await txn.insert('sync_queue', evSaleCompleted.toJson());
    });
  }

  // ────────────────────────────────────────────────────────────────────
  // Encolar eventos de producto
  // ────────────────────────────────────────────────────────────────────

  /// Re-encola un PRODUCT_CREATED para un producto local que no tiene mapeo
  /// de servidor. Solo lo encola si no hay ya un evento pendiente para él.
  /// MAXIMO 2 INTENTOS para evitar sincronización infinita de eventos viejos.
  Future<void> reencolarProductoSinMapeo(String localId) async {
    final db = await _dbHelper.database;

    // Verificar que no haya ya un PRODUCT_CREATED pendiente para este producto
    final existente = await db.query(
      'sync_queue',
      where: "tipo = 'PRODUCT_CREATED' AND sincronizado = 0 "
          "AND payload LIKE ?",
      whereArgs: ['%"localId":"$localId"%'],
      limit: 1,
    );
    if (existente.isNotEmpty) return; // Ya hay uno pendiente

    // Verificar intentos previos (max 2 para evitar eventos viejos perpetuos)
    final intentosPrevios = await db.rawQuery(
      'SELECT intentos FROM sync_queue WHERE tipo = ? AND payload LIKE ? LIMIT 1',
      ['PRODUCT_CREATED', '%"localId":"$localId"%'],
    );
    if (intentosPrevios.isNotEmpty) {
      final intentos = (intentosPrevios.first['intentos'] as int?) ?? 0;
      if (intentos >= 2) {
        // Ya intentó 2 veces, no re-encolar más
        return;
      }
    }

    // Recuperar datos del producto de la BD local
    final rows = await db.query(
      'productos',
      where: 'id = ?',
      whereArgs: [localId],
      limit: 1,
    );
    if (rows.isEmpty) return;

    final row = rows.first;
    final ev = SyncEvent(
      id: const Uuid().v4(),
      tipo: SyncEventTipo.productCreated,
      payload: {
        'storeId': AppConfig.storeId,
        'localId': localId,
        'sku': row['codigo'] as String? ?? localId,
        'name': row['nombre'] as String? ?? '',
        if (row['supplier_id'] != null) 'supplierId': row['supplier_id'],
        'priceCents': (((row['precio_venta'] as num?)?.toDouble() ?? 0) * 100).round(),
        'priceUsdCents':
            (((row['precio_usd'] as num?)?.toDouble() ?? 0) * 100).round(),
        'unitsPerBox': (row['unidades_por_caja'] as int?) ?? 1,
        'stockQty': (row['stock_actual'] as int?) ?? 0,
        'lowStockAt': (row['stock_minimo'] as int?) ?? 5,
        'active': (row['activo'] as int?) == 1,
        if (row['descripcion'] != null) 'supplierName': row['descripcion'],
        if (row['costo_cup'] != null)
          'costCents':
              (((row['costo_cup'] as num?)?.toDouble() ?? 0) * 100).round(),
      },
      tsCliente: DateTime.now().millisecondsSinceEpoch,
      createdAt: DateTime.now().toIso8601String(),
    );
    await db.insert('sync_queue', ev.toJson());
  }

  Future<void> encolarProductoCreado(Producto p) async {
    final db = await _dbHelper.database;
    final ev = SyncEvent(
      id: const Uuid().v4(),
      tipo: SyncEventTipo.productCreated,
      payload: {
        'storeId': AppConfig.storeId,
        'localId': p.id,
        ..._productoPayload(p),
      },
      tsCliente: DateTime.now().millisecondsSinceEpoch,
      createdAt: DateTime.now().toIso8601String(),
    );
    await db.insert('sync_queue', ev.toJson());
  }

  Future<void> encolarProductoActualizado(Producto p) async {
    final db = await _dbHelper.database;
    final serverProductId = await obtenerServerId(p.id);
    final ev = SyncEvent(
      id: const Uuid().v4(),
      tipo: SyncEventTipo.productUpdated,
      payload: {
        'localId': p.id,
        if (serverProductId != null) 'serverId': serverProductId,
        ..._productoPayload(p),
      },
      tsCliente: DateTime.now().millisecondsSinceEpoch,
      createdAt: DateTime.now().toIso8601String(),
    );
    await db.insert('sync_queue', ev.toJson());
  }

  Future<void> encolarProductoEliminado(String productoId) async {
    final db = await _dbHelper.database;
    final serverProductId = await obtenerServerId(productoId);
    final ev = SyncEvent(
      id: const Uuid().v4(),
      tipo: SyncEventTipo.productDeleted,
      payload: {
        'localId': productoId,
        if (serverProductId != null) 'serverId': serverProductId,
      },
      tsCliente: DateTime.now().millisecondsSinceEpoch,
      createdAt: DateTime.now().toIso8601String(),
    );
    await db.insert('sync_queue', ev.toJson());
  }

  // ────────────────────────────────────────────────────────────────────
  // Lectura y marcado de eventos
  // ────────────────────────────────────────────────────────────────────

  /// Devuelve todos los eventos pendientes de sincronizar.
  Future<List<SyncEvent>> obtenerPendientes() async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'sync_queue',
      where: 'sincronizado = 0',
      orderBy: 'ts_cliente ASC',
    );
    return rows.map(SyncEvent.fromJson).toList();
  }

  /// Cuenta cuántos eventos hay pendientes de sincronizar.
  Future<int> contarPendientes() async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as c FROM sync_queue WHERE sincronizado = 0',
    );
    return (result.first['c'] as int?) ?? 0;
  }

  /// Limpia eventos con demasiados intentos fallidos.
  /// Útil para limpiar cola de eventos viejos problema.
  Future<int> limpiarIntentosExcesivos({int maxIntentos = 2}) async {
    final db = await _dbHelper.database;
    final result = await db.rawDelete(
      'sync_queue WHERE sincronizado = 0 AND intentos >= ?',
      [maxIntentos],
    );
    return result;
  }

  /// Marca una lista de eventos como sincronizados.
  Future<void> marcarSincronizados(List<String> ids) async {
    if (ids.isEmpty) return;
    final db = await _dbHelper.database;
    final placeholders = List.filled(ids.length, '?').join(', ');
    await db.rawUpdate(
      'UPDATE sync_queue SET sincronizado = 1 WHERE id IN ($placeholders)',
      ids,
    );
  }

  /// Incrementa el contador de intentos fallidos para un evento.
  Future<void> incrementarIntentos(String id) async {
    final db = await _dbHelper.database;
    await db.rawUpdate(
      'UPDATE sync_queue SET intentos = intentos + 1 WHERE id = ?',
      [id],
    );
  }

  // ────────────────────────────────────────────────────────────────────
  // Mapeo de IDs de producto
  // ────────────────────────────────────────────────────────────────────

  /// Guarda o actualiza el mapeo local_id → server_id.
  Future<void> guardarMapeoProducto({
    required String localId,
    required String serverId,
    required String serverSku,
  }) async {
    final db = await _dbHelper.database;
    await db.insert(
      'producto_server_map',
      {
        'local_id': localId,
        'server_id': serverId,
        'server_sku': serverSku,
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Guarda múltiples mapeos de una vez (al obtener catálogo del servidor).
  Future<void> guardarMapeos(List<Map<String, String>> mapeos) async {
    if (mapeos.isEmpty) return;
    final db = await _dbHelper.database;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      for (final m in mapeos) {
        await txn.insert(
          'producto_server_map',
          {
            'local_id': m['local_id']!,
            'server_id': m['server_id']!,
            'server_sku': m['server_sku']!,
            'updated_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<String?> obtenerServerId(String localId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'producto_server_map',
      columns: ['server_id'],
      where: 'local_id = ?',
      whereArgs: [localId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['server_id'] as String?;
  }

  /// Tras PATCH 200 con cuerpo `{"product":{...,"active":...}}`, alinea `activo` en SQLite.
  Future<void> aplicarRespuestaPatchProductoServidor(
      Map<String, dynamic> responseJson) async {
    final raw = responseJson['product'];
    if (raw is! Map) return;
    final product = Map<String, dynamic>.from(raw);
    final serverId = product['id'] as String?;
    if (serverId == null) return;

    final active = _serverProductActiveFromPayload(
      _mergedServerProductMap(product),
    );
    if (active == null) return;

    final db = await _dbHelper.database;
    final mapRows = await db.query(
      'producto_server_map',
      columns: ['local_id'],
      where: 'server_id = ?',
      whereArgs: [serverId],
      limit: 1,
    );
    if (mapRows.isEmpty) return;
    final localId = mapRows.first['local_id'] as String;
    await db.update(
      'productos',
      {'activo': active ? 1 : 0},
      where: 'id = ?',
      whereArgs: [localId],
    );
  }

  /// Sincroniza el catálogo del servidor con la BD local.
  /// - Inserta productos nuevos.
  /// - Actualiza stock, precios y nombre de productos ya mapeados.
  /// Devuelve el total de cambios (inserciones + actualizaciones).
  Future<int> sincronizarProductosDesdeServidor(
      List<Map<String, dynamic>> serverProducts) async {
    if (serverProducts.isEmpty) return 0;
    final db = await _dbHelper.database;
    int cambios = 0;

    for (final sp in serverProducts) {
      final flat = _mergedServerProductMap(sp);
      final serverId = flat['id'] as String?;
      final sku = flat['sku'] as String?;
      if (serverId == null || sku == null) continue;

      // Extraer campos del servidor con parseo defensivo (tras aplanar anidados).
      final nombre = flat['name'] as String? ??
          flat['nombre'] as String? ??
          'Producto sin nombre';
      final priceCents = (flat['priceCents'] as num?)?.toInt() ?? 0;
      final rawCostCents = flat['costCents'] ?? flat['cost_cents'];
      final int? costCents = rawCostCents == null
          ? null
          : (rawCostCents as num).toInt();
      // El servidor puede devolver el USD como 'priceUsdCents' o 'priceUsd'
      final rawUsd =
          flat['priceUsdCents'] ?? flat['priceUsd'] ?? flat['price_usd_cents'];
      final priceUsdCents = (rawUsd as num?)?.toInt() ?? 0;
      final unitsPerBox = (flat['unitsPerBox'] as num?)?.toInt() ?? 1;
      final stockQty = (flat['stockQty'] as num?)?.toInt() ?? 0;
      final lowStockAt = (flat['lowStockAt'] as num?)?.toInt() ?? 5;

      // 1. ¿Ya tenemos mapeo para este server_id?
      final existingMap = await db.query(
        'producto_server_map',
        columns: ['local_id'],
        where: 'server_id = ?',
        whereArgs: [serverId],
        limit: 1,
      );

      final activeFromServer = _serverProductActiveFromPayload(flat);
      final supplierName = flat['supplierName'] as String?;
      final supplierId = flat['supplierId'] as String?;

      Map<String, dynamic> filaActualizacionServidor() {
        final m = <String, dynamic>{
          'nombre': nombre,
          'descripcion': supplierName,
          'supplier_id': supplierId,
          'precio_venta': priceCents / 100.0,
          'precio_usd': priceUsdCents / 100.0,
          'unidades_por_caja': unitsPerBox,
          'stock_actual': stockQty,
          'stock_minimo': lowStockAt,
        };
        if (activeFromServer != null) {
          m['activo'] = activeFromServer ? 1 : 0;
        }
        if (costCents != null) {
          m['costo_cup'] = (costCents / 100).round();
        }
        return m;
      }

      if (existingMap.isNotEmpty) {
        // Producto ya mapeado → actualizar datos frescos del servidor
        final localId = existingMap.first['local_id'] as String;
        await db.update(
          'productos',
          filaActualizacionServidor(),
          where: 'id = ?',
          whereArgs: [localId],
        );
        cambios++;
        continue;
      }

      // 2. ¿Existe un producto local con este SKU?
      final existingBySku = await db.query(
        'productos',
        columns: ['id'],
        where: 'codigo = ?',
        whereArgs: [sku],
        limit: 1,
      );

      String localId;
      if (existingBySku.isNotEmpty) {
        // Ya existe localmente → actualizar y crear mapeo
        localId = existingBySku.first['id'] as String;
        await db.update(
          'productos',
          filaActualizacionServidor(),
          where: 'id = ?',
          whereArgs: [localId],
        );
        cambios++;
      } else {
        // Crear producto nuevo a partir del catálogo del servidor
        localId = const Uuid().v4();
        final rowId = await db.insert(
          'productos',
          {
            'id': localId,
            'codigo': sku,
            'nombre': nombre,
            'descripcion': supplierName,
            'supplier_id': supplierId,
            'precio_venta': priceCents / 100.0,
            'precio_usd': priceUsdCents / 100.0,
            'unidades_por_caja': unitsPerBox,
            'stock_actual': stockQty,
            'stock_minimo': lowStockAt,
            'inicio': stockQty,
            'activo': (activeFromServer ?? true) ? 1 : 0,
            if (costCents != null) 'costo_cup': (costCents / 100).round(),
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
        if (rowId > 0) cambios++;
      }

      // 3. Guardar/actualizar el mapeo local_id → server_id
      await db.insert(
        'producto_server_map',
        {
          'local_id': localId,
          'server_id': serverId,
          'server_sku': sku,
          'updated_at': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    return cambios;
  }

  /// Devuelve {server_id, server_sku} desde el mapeo, o null si no existe.
  Future<Map<String, String>?> _obtenerMapeoTxn(
      dynamic txn, String localId) async {
    final rows = await txn.query(
      'producto_server_map',
      columns: ['server_id', 'server_sku'],
      where: 'local_id = ?',
      whereArgs: [localId],
      limit: 1,
    ) as List<Map<String, dynamic>>;
    if (rows.isEmpty) return null;
    return {
      'server_id': rows.first['server_id'] as String,
      'server_sku': rows.first['server_sku'] as String,
    };
  }

  /// Versión pública: devuelve {server_id, server_sku} para uso en SyncBloc.
  Future<Map<String, String>?> obtenerMapeoCompleto(String localId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'producto_server_map',
      columns: ['server_id', 'server_sku'],
      where: 'local_id = ?',
      whereArgs: [localId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return {
      'server_id': rows.first['server_id'] as String,
      'server_sku': rows.first['server_sku'] as String,
    };
  }

  // ────────────────────────────────────────────────────────────────────
  // Helpers internos
  // ────────────────────────────────────────────────────────────────────

  Map<String, dynamic> _productoPayload(Producto p) => {
        'storeId': AppConfig.storeId,
        'sku': p.codigo,
        'name': p.nombre,
        if (p.supplierId != null) 'supplierId': p.supplierId,
        'priceCents': p.precioVenta * 100,
        'priceUsdCents': ((p.precioUSD ?? 0) * 100).round(),
        'unitsPerBox': p.unidadesPorCaja ?? 1,
        'stockQty': p.stockActual ?? 0,
        'lowStockAt': p.stockMinimo ?? 5,
        'active': p.activo,
        if (p.descripcion != null) 'supplierName': p.descripcion,
        if (p.precioCosto != null) 'costCents': p.precioCosto! * 100,
      };
}
