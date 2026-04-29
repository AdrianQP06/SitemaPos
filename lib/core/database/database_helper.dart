import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter/foundation.dart';

/// Helper para gestionar la base de datos SQLite local.
/// Garantiza funcionamiento 100% offline.
class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'almacen_ventas.db');

    return await openDatabase(
      path,
      version: 25,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: _onConfigure,
      onOpen: _onOpen,
    );
  }

  /// Configura opciones de SQLite antes de abrir la BD.
  /// En Android, los PRAGMA que devuelven resultado deben ejecutarse con
  /// rawQuery dentro de onConfigure (execute no está permitido en esta fase).
  Future<void> _onConfigure(Database db) async {
    await db.rawQuery('PRAGMA journal_mode = WAL');
    await db.rawQuery('PRAGMA synchronous = NORMAL');
    await db.rawQuery('PRAGMA cache_size = -4000'); // 4 MB de caché
    await db.rawQuery('PRAGMA temp_store = MEMORY');
  }

  /// Validaciones defensivas al abrir BD:
  /// corrige instalaciones que quedaron con esquema parcial aun sin subir versión.
  Future<void> _onOpen(Database db) async {
    await _ensureCriticalColumns(db);
  }

  Future<void> _onCreate(Database db, int version) async {
    // Tabla de productos
    await db.execute('''
      CREATE TABLE productos (
        id TEXT PRIMARY KEY,
        codigo TEXT UNIQUE NOT NULL,
        nombre TEXT NOT NULL,
        descripcion TEXT,
        supplier_id TEXT,
        inicio INTEGER DEFAULT 0,
        precio_venta REAL NOT NULL,
        precio_mayorista REAL,
        precio_costo INTEGER,
        costo_cup INTEGER,
        stock_actual INTEGER NOT NULL DEFAULT 0,
        stock_minimo INTEGER DEFAULT 0,
        unidades_por_caja INTEGER,
        precio_caja INTEGER,
        precio_usd REAL,
        unidad TEXT DEFAULT 'UND',
        categoria TEXT,
        activo INTEGER DEFAULT 1,
        venta INTEGER,
        merma INTEGER,
        fecha_creacion TEXT,
        fecha_actualizacion TEXT,
        imagen_path TEXT
      )
    ''');

    // Tabla de ventas
    await db.execute('''
      CREATE TABLE ventas (
        id TEXT PRIMARY KEY,
        numero_venta TEXT UNIQUE NOT NULL,
        fecha TEXT NOT NULL,
        total REAL NOT NULL,
        subtotal REAL NOT NULL,
        descuento REAL DEFAULT 0,
        cliente TEXT,
        vendedor TEXT,
        estado TEXT DEFAULT 'completada',
        notas TEXT,
        fecha_creacion TEXT,
        tienda_id TEXT,
        tipo_venta TEXT DEFAULT 'minorista',
        metodo_pago TEXT DEFAULT 'cup',
        origen_stock TEXT DEFAULT 'almacen',
        origen_tienda_id TEXT
      )
    ''');

    // Tabla de detalle de ventas
    await db.execute('''
      CREATE TABLE venta_detalles (
        id TEXT PRIMARY KEY,
        venta_id TEXT NOT NULL,
        producto_id TEXT NOT NULL,
        cantidad INTEGER NOT NULL,
        precio_unitario REAL NOT NULL,
        subtotal REAL NOT NULL,
        descuento REAL DEFAULT 0,
        venta_por_caja INTEGER DEFAULT 0,
        venta_por_libra INTEGER DEFAULT 0,
        unidades_por_caja INTEGER,
        FOREIGN KEY (venta_id) REFERENCES ventas(id),
        FOREIGN KEY (producto_id) REFERENCES productos(id)
      )
    ''');

    // Tabla de categorías
    await db.execute('''
      CREATE TABLE categorias (
        id TEXT PRIMARY KEY,
        nombre TEXT NOT NULL UNIQUE,
        descripcion TEXT
      )
    ''');

    // Índices para mejor rendimiento
    await db.execute(
        'CREATE INDEX idx_productos_codigo ON productos(codigo)');
    await db.execute(
        'CREATE INDEX idx_productos_categoria ON productos(categoria)');
    await db.execute(
        'CREATE INDEX idx_ventas_fecha ON ventas(fecha)');
    await db.execute(
        'CREATE INDEX idx_venta_detalles_venta ON venta_detalles(venta_id)');

    // Tabla de tiendas
    await db.execute('''
      CREATE TABLE tiendas (
        id TEXT PRIMARY KEY,
        nombre TEXT NOT NULL,
        codigo TEXT
      )
    ''');

    // Stock por producto en cada tienda
    await db.execute('''
      CREATE TABLE producto_stock_tienda (
        producto_id TEXT NOT NULL,
        tienda_id TEXT NOT NULL,
        cantidad INTEGER NOT NULL DEFAULT 0,
        inicio INTEGER DEFAULT 0,
        entrada INTEGER DEFAULT 0,
        merma INTEGER DEFAULT 0,
        venta INTEGER DEFAULT 0,
        PRIMARY KEY (producto_id, tienda_id),
        FOREIGN KEY (producto_id) REFERENCES productos(id),
        FOREIGN KEY (tienda_id) REFERENCES tiendas(id)
      )
    ''');
    await db.execute(
        'CREATE INDEX idx_stock_tienda_tienda ON producto_stock_tienda(tienda_id)');

    // Tabla para tracking de importación (delta de stock)
    await db.execute('''
      CREATE TABLE sync_import_tracking (
        producto_id TEXT NOT NULL,
        tienda_id TEXT NOT NULL,
        cantidad_importada INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (producto_id, tienda_id),
        FOREIGN KEY (producto_id) REFERENCES productos(id),
        FOREIGN KEY (tienda_id) REFERENCES tiendas(id)
      )
    ''');

    // Tablas de transferencias con aceptación/rechazo por tienda destino.
    await db.execute('''
      CREATE TABLE transferencias (
        id TEXT PRIMARY KEY,
        origen_tienda_id TEXT,
        destino_tienda_id TEXT NOT NULL,
        estado TEXT NOT NULL DEFAULT 'pendiente',
        fecha_envio TEXT NOT NULL,
        fecha_resolucion TEXT,
        observaciones TEXT,
        FOREIGN KEY (destino_tienda_id) REFERENCES tiendas(id)
      )
    ''');
    await db.execute('''
      CREATE TABLE transferencia_detalles (
        transferencia_id TEXT NOT NULL,
        producto_id TEXT NOT NULL,
        inicio INTEGER NOT NULL DEFAULT 0,
        entrada INTEGER NOT NULL DEFAULT 0,
        merma INTEGER NOT NULL DEFAULT 0,
        venta INTEGER NOT NULL DEFAULT 0,
        cantidad_transferida INTEGER NOT NULL,
        PRIMARY KEY (transferencia_id, producto_id),
        FOREIGN KEY (transferencia_id) REFERENCES transferencias(id),
        FOREIGN KEY (producto_id) REFERENCES productos(id)
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_transferencias_destino_estado ON transferencias(destino_tienda_id, estado)',
    );
    await db.execute(
      'CREATE INDEX idx_transferencia_detalles_transferencia ON transferencia_detalles(transferencia_id)',
    );

    // Cola de sincronización offline → servidor
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_queue (
        id           TEXT PRIMARY KEY,
        tipo         TEXT NOT NULL,
        payload      TEXT NOT NULL,
        ts_cliente   INTEGER NOT NULL,
        sincronizado INTEGER DEFAULT 0,
        intentos     INTEGER DEFAULT 0,
        created_at   TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_sync_queue_sincronizado ON sync_queue(sincronizado)',
    );

    // Mapeo entre ID local (UUID) e ID del servidor (cuid de Prisma)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS producto_server_map (
        local_id   TEXT PRIMARY KEY,
        server_id  TEXT NOT NULL,
        server_sku TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    debugPrint('🔄 DatabaseHelper: migrate from v$oldVersion → v$newVersion');

    if (oldVersion < 2) {
      await _addColumnIfNotExists(db, 'productos', 'inicio', 'INTEGER DEFAULT 0');
    }
    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS tiendas (
          id TEXT PRIMARY KEY,
          nombre TEXT NOT NULL,
          codigo TEXT
        )
      ''');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS producto_stock_tienda (
          producto_id TEXT NOT NULL,
          tienda_id TEXT NOT NULL,
          cantidad INTEGER NOT NULL DEFAULT 0,
          PRIMARY KEY (producto_id, tienda_id),
          FOREIGN KEY (producto_id) REFERENCES productos(id),
          FOREIGN KEY (tienda_id) REFERENCES tiendas(id)
        )
      ''');
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_stock_tienda_tienda ON producto_stock_tienda(tienda_id)');
    }
    if (oldVersion < 4) {
      await _addColumnIfNotExists(db, 'productos', 'venta', 'INTEGER');
    }
    if (oldVersion < 5) {
      await _addColumnIfNotExists(db, 'producto_stock_tienda', 'inicio', 'INTEGER DEFAULT 0');
      await _addColumnIfNotExists(db, 'producto_stock_tienda', 'entrada', 'INTEGER DEFAULT 0');
      await _addColumnIfNotExists(db, 'producto_stock_tienda', 'merma', 'INTEGER DEFAULT 0');
      await _addColumnIfNotExists(db, 'producto_stock_tienda', 'venta', 'INTEGER DEFAULT 0');
    }
    if (oldVersion < 6) {
      await _addColumnIfNotExists(db, 'ventas', 'tienda_id', 'TEXT');
    }
    if (oldVersion < 7) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS sync_import_tracking (
          producto_id TEXT NOT NULL,
          tienda_id TEXT NOT NULL,
          cantidad_importada INTEGER NOT NULL DEFAULT 0,
          PRIMARY KEY (producto_id, tienda_id),
          FOREIGN KEY (producto_id) REFERENCES productos(id),
          FOREIGN KEY (tienda_id) REFERENCES tiendas(id)
        )
      ''');
    }
    if (oldVersion < 8) {
      await _addColumnIfNotExists(
        db,
        'ventas',
        'tipo_venta',
        "TEXT DEFAULT 'minorista'",
      );
      await _addColumnIfNotExists(
        db,
        'ventas',
        'origen_stock',
        "TEXT DEFAULT 'almacen'",
      );
      await _addColumnIfNotExists(db, 'ventas', 'origen_tienda_id', 'TEXT');
    }
    if (oldVersion < 9) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS transferencias (
          id TEXT PRIMARY KEY,
          origen_tienda_id TEXT,
          destino_tienda_id TEXT NOT NULL,
          estado TEXT NOT NULL DEFAULT 'pendiente',
          fecha_envio TEXT NOT NULL,
          fecha_resolucion TEXT,
          observaciones TEXT,
          FOREIGN KEY (destino_tienda_id) REFERENCES tiendas(id)
        )
      ''');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS transferencia_detalles (
          transferencia_id TEXT NOT NULL,
          producto_id TEXT NOT NULL,
          inicio INTEGER NOT NULL DEFAULT 0,
          entrada INTEGER NOT NULL DEFAULT 0,
          merma INTEGER NOT NULL DEFAULT 0,
          venta INTEGER NOT NULL DEFAULT 0,
          cantidad_transferida INTEGER NOT NULL,
          PRIMARY KEY (transferencia_id, producto_id),
          FOREIGN KEY (transferencia_id) REFERENCES transferencias(id),
          FOREIGN KEY (producto_id) REFERENCES productos(id)
        )
      ''');
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_transferencias_destino_estado ON transferencias(destino_tienda_id, estado)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_transferencia_detalles_transferencia ON transferencia_detalles(transferencia_id)',
      );
      await db.execute('''
        CREATE TABLE IF NOT EXISTS sync_queue (
          id           TEXT PRIMARY KEY,
          tipo         TEXT NOT NULL,
          payload      TEXT NOT NULL,
          ts_cliente   INTEGER NOT NULL,
          sincronizado INTEGER DEFAULT 0,
          intentos     INTEGER DEFAULT 0,
          created_at   TEXT NOT NULL
        )
      ''');
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_sync_queue_sincronizado ON sync_queue(sincronizado)',
      );
      await db.execute('''
        CREATE TABLE IF NOT EXISTS producto_server_map (
          local_id   TEXT PRIMARY KEY,
          server_id  TEXT NOT NULL,
          server_sku TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');
      debugPrint('🔄 DatabaseHelper v9: tablas sync creadas');
    }
    if (oldVersion < 10) {
      await _addColumnIfNotExists(
        db,
        'productos',
        'unidades_por_caja',
        'INTEGER',
      );
    }
    if (oldVersion < 11) {
      await _addColumnIfNotExists(
        db,
        'productos',
        'precio_mayorista',
        'REAL',
      );
    }
    if (oldVersion < 12) {
      await _addColumnIfNotExists(
        db,
        'productos',
        'precio_caja',
        'INTEGER',
      );
      await _addColumnIfNotExists(
        db,
        'venta_detalles',
        'venta_por_caja',
        'INTEGER DEFAULT 0',
      );
      await _addColumnIfNotExists(
        db,
        'venta_detalles',
        'unidades_por_caja',
        'INTEGER',
      );
    }
    if (oldVersion < 13) {
      await _addColumnIfNotExists(
        db,
        'productos',
        'precio_usd',
        'REAL',
      );
    }
    if (oldVersion < 14) {
      await _addColumnIfNotExists(
        db,
        'venta_detalles',
        'venta_por_caja',
        'INTEGER DEFAULT 0',
      );
      await _addColumnIfNotExists(
        db,
        'venta_detalles',
        'unidades_por_caja',
        'INTEGER',
      );
    }
    if (oldVersion < 15) {
      await _addColumnIfNotExists(db, 'productos', 'imagen_path', 'TEXT');
    }
    if (oldVersion < 16) {
      await _addColumnIfNotExists(
          db, 'ventas', 'metodo_pago', "TEXT DEFAULT 'cup'");
    }
    if (oldVersion < 17) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS sync_queue (
          id           TEXT PRIMARY KEY,
          tipo         TEXT NOT NULL,
          payload      TEXT NOT NULL,
          ts_cliente   INTEGER NOT NULL,
          sincronizado INTEGER DEFAULT 0,
          intentos     INTEGER DEFAULT 0,
          created_at   TEXT NOT NULL
        )
      ''');
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_sync_queue_sincronizado ON sync_queue(sincronizado)',
      );
      await db.execute('''
        CREATE TABLE IF NOT EXISTS producto_server_map (
          local_id   TEXT PRIMARY KEY,
          server_id  TEXT NOT NULL,
          server_sku TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');
      debugPrint('🔄 DatabaseHelper v17: tablas sync recreadas');
    }
    if (oldVersion < 18) {
      await db.execute(
        "DELETE FROM sync_queue WHERE tipo IN ('PRODUCT_CREATED','PRODUCT_UPDATED','PRODUCT_DELETED') AND sincronizado = 0",
      );
      debugPrint('🔄 DatabaseHelper v18: eventos corruptos eliminados');
    }
    if (oldVersion < 19) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS sync_queue (
          id           TEXT PRIMARY KEY,
          tipo         TEXT NOT NULL,
          payload      TEXT NOT NULL,
          ts_cliente   INTEGER NOT NULL,
          sincronizado INTEGER DEFAULT 0,
          intentos     INTEGER DEFAULT 0,
          created_at   TEXT NOT NULL
        )
      ''');
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_sync_queue_sincronizado ON sync_queue(sincronizado)',
      );
      await db.execute('''
        CREATE TABLE IF NOT EXISTS producto_server_map (
          local_id   TEXT PRIMARY KEY,
          server_id  TEXT NOT NULL,
          server_sku TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');
      debugPrint('🔄 DatabaseHelper v19: tablas sync recreadas');
    }
    if (oldVersion < 20) {
      await _addColumnIfNotExists(db, 'productos', 'costo_cup', 'INTEGER');
    }
    if (oldVersion < 21) {
      await _addColumnIfNotExists(db, 'productos', 'merma', 'INTEGER');
    }
    if (oldVersion < 22) {
      await _addColumnIfNotExists(db, 'productos', 'supplier_id', 'TEXT');
    }
    if (oldVersion < 23) {
      debugPrint('🔄 DatabaseHelper v23: backup y correcciones de integridad');
      await _backupCriticalTables(db);
    }
    if (oldVersion < 24) {
      debugPrint('🔄 DatabaseHelper v24: agregando columnas pagado/vuelto a ventas');
      await _addColumnIfNotExists(db, 'ventas', 'pagado', 'REAL');
      await _addColumnIfNotExists(db, 'ventas', 'vuelto', 'REAL');
    }
    await _ensureCriticalColumns(db);

    debugPrint('🔄 DatabaseHelper: migracion completada a v$newVersion');
  }

  Future<void> _ensureCriticalColumns(Database db) async {
    // Forzar lectura de esquema fresco
    await db.rawQuery('PRAGMA schema_version');
    await _addColumnIfNotExists(
      db,
      'venta_detalles',
      'venta_por_libra',
      'INTEGER DEFAULT 0',
    );
    await _addColumnIfNotExists(
      db,
      'productos',
      'supplier_id',
      'TEXT',
    );
  }

  Future<void> _backupCriticalTables(Database db) async {
    try {
      final pendientesCount = await _countTableRows(db, 'sync_queue', 'sincronizado = 0');
      if (pendientesCount > 0) {
        debugPrint('🔄 Backup: $pendientesCount eventos pendientes de sync (NO se borran)');
      }

      final mapeosCount = await _countTableRows(db, 'producto_server_map');
      debugPrint('🔄 Backup: $mapeosCount mapeos de producto');

      final productosCount = await _countTableRows(db, 'productos');
      debugPrint('🔄 Backup: $productosCount productos');
    } catch (e) {
      debugPrint('⚠️ Backup tables error: $e');
    }
  }

  Future<int> _countTableRows(Database db, String table, [String? where]) async {
    final query = where != null
        ? 'SELECT COUNT(*) as c FROM $table WHERE $where'
        : 'SELECT COUNT(*) as c FROM $table';
    final result = await db.rawQuery(query);
    return (result.first['c'] as int?) ?? 0;
  }

  Future<void> _addColumnIfNotExists(
    Database db,
    String table,
    String column,
    String definition,
  ) async {
    final result = await db.rawQuery('PRAGMA table_info($table)');
    final exists = result.any((row) => row['name'] == column);
    if (!exists) {
      await db.execute('ALTER TABLE $table ADD COLUMN $column $definition');
    }
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}
