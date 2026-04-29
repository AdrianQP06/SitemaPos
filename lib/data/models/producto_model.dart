import '../../domain/entities/index.dart';

bool _activoDesdeSql(dynamic v, {bool siNull = true}) {
  if (v == null) return siNull;
  if (v is bool) return v;
  if (v is int) return v != 0;
  if (v is num) return v != 0;
  return siNull;
}

/// Modelo de datos para Producto (mapeo con base de datos).
class ProductoModel extends Producto {
  const ProductoModel({
    required super.id,
    required super.codigo,
    required super.nombre,
    super.descripcion,
    super.supplierId,
    super.inicio,
    super.entrada,
    required super.precioVenta,
    super.precioCosto,
    super.precioUSD,
    super.stockActual,
    super.stockMinimo,
    super.unidadesPorCaja,
    super.precioCaja,
    super.unidad = 'UND',
    super.activo = true,
    super.fechaCreacion,
    super.fechaActualizacion,
    super.merma,
    super.venta,
    super.imagenPath,
  });

  factory ProductoModel.fromJson(Map<String, dynamic> json) {
    return ProductoModel(
      id: json['id'] as String,
      codigo: json['codigo'] as String,
      nombre: json['nombre'] as String,
      descripcion: json['descripcion'] as String?,
      supplierId: json['supplier_id'] as String?,
      inicio: json['inicio'] != null ? (json['inicio'] as num).toInt() : null,
      entrada: json['entrada'] != null
          ? (json['entrada'] as num).toInt()
          : (json['precio_costo'] != null ? (json['precio_costo'] as num).toInt() : null),
      precioVenta: (json['precio_venta'] as num).toInt(),
      precioCosto: json['costo_cup'] != null
          ? (json['costo_cup'] as num).toInt()
          : null,
      precioUSD: json['precio_usd'] != null
          ? (json['precio_usd'] as num).toDouble()
          : null,
      stockActual: json['stock_actual'] != null ? (json['stock_actual'] as num).toInt() : null,
      stockMinimo: json['stock_minimo'] != null ? (json['stock_minimo'] as num).toInt() : null,
      unidadesPorCaja: json['unidades_por_caja'] != null
          ? (json['unidades_por_caja'] as num).toInt()
          : null,
      precioCaja: json['precio_caja'] != null
          ? (json['precio_caja'] as num).toInt()
          : null,
      venta: json['venta'] != null ? (json['venta'] as num).toInt() : null,
      merma: json['merma'] != null ? (json['merma'] as num).toInt() : null,
      unidad: json['unidad'] as String? ?? 'UND',
      activo: _activoDesdeSql(json['activo']),
      fechaCreacion: json['fecha_creacion'] != null
          ? DateTime.parse(json['fecha_creacion'] as String)
          : null,
      fechaActualizacion: json['fecha_actualizacion'] != null
          ? DateTime.parse(json['fecha_actualizacion'] as String)
          : null,
      imagenPath: json['imagen_path'] as String?,
    );
  }

  factory ProductoModel.fromEntity(Producto entity) {
    return ProductoModel(
      id: entity.id,
      codigo: entity.codigo,
      nombre: entity.nombre,
      descripcion: entity.descripcion,
      supplierId: entity.supplierId,
      inicio: entity.inicio,
      entrada: entity.entrada,
      precioVenta: entity.precioVenta,
      precioCosto: entity.precioCosto,
      precioUSD: entity.precioUSD,
      stockActual: entity.stockActual,
      stockMinimo: entity.stockMinimo,
      unidadesPorCaja: entity.unidadesPorCaja,
      precioCaja: entity.precioCaja,
      venta: entity.venta,
      merma: entity.merma,
      unidad: entity.unidad,
      activo: entity.activo,
      fechaCreacion: entity.fechaCreacion,
      fechaActualizacion: entity.fechaActualizacion,
      imagenPath: entity.imagenPath,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'codigo': codigo,
      'nombre': nombre,
      'descripcion': descripcion,
      'supplier_id': supplierId,
      'inicio': inicio,
      'precio_costo': entrada,
      'costo_cup': precioCosto,
      'precio_venta': precioVenta,
      'precio_usd': precioUSD,
      'stock_actual': stockActual ?? 0,
      'stock_minimo': stockMinimo,
      'unidades_por_caja': unidadesPorCaja,
      'precio_caja': precioCaja,
      'venta': venta,
      'merma': merma,
      'unidad': unidad,
      'activo': activo ? 1 : 0,
      'fecha_creacion': fechaCreacion?.toIso8601String(),
      'fecha_actualizacion': fechaActualizacion?.toIso8601String(),
      'imagen_path': imagenPath,
    };
  }
}
