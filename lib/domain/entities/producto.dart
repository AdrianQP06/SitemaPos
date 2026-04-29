import 'package:equatable/equatable.dart';

/// Indica cómo se mide/vende un producto.
enum TipoUnidad {
  unidad,
  caja,
  libra;

  /// Nombre mostrao en UI.
  String get label => switch (this) {
        TipoUnidad.unidad => 'Unidad',
        TipoUnidad.caja => 'Caja',
        TipoUnidad.libra => 'Libra',
      };

  /// Abreviatura mostraa en listas/tickets.
  String get abrev => switch (this) {
        TipoUnidad.unidad => 'und',
        TipoUnidad.caja => 'cja',
        TipoUnidad.libra => 'lb',
      };

  static TipoUnidad fromString(String? s) => switch (s) {
        'caja' => TipoUnidad.caja,
        'libra' => TipoUnidad.libra,
        _ => TipoUnidad.unidad,
      };
}

/// Entidad de dominio que representa un producto en el almacén.
class Producto extends Equatable {
  final String id;
  final String codigo;
  final String nombre;
  final String? descripcion;
  /// Nomenclador de proveedor (FK del maestro en servidor).
  /// Si existe, permite enlazar correctamente el producto remoto.
  final String? supplierId;
  final int? inicio;
  final int? entrada;
  final int precioVenta;
  /// Costo unitario en CUP (opcional). En SQLite: columna `costo_cup`.
  final int? precioCosto;
  final double? precioUSD;
  final int? stockActual;
  final int? stockMinimo;
  final int? unidadesPorCaja;
  final int? precioCaja;
  final String? unidad;
  final bool activo;
  final DateTime? fechaCreacion;
  final DateTime? fechaActualizacion;
  final int? merma;
  final int? venta;

  /// Ruta local al archivo de imagen del producto (puede ser null).
  final String? imagenPath;

  /// Tipo de venta derivado del campo [unidad].
  /// Si unidad contiene "caja" o "cja" → caja, si contiene "lb/libra" → libra, sinon unidad.
  TipoUnidad get tipoUnidad {
    final u = unidad?.toLowerCase() ?? '';
    if (u.contains('caja') || u.contains('cja')) return TipoUnidad.caja;
    if (u.contains('lb') || u.contains('libra')) return TipoUnidad.libra;
    return TipoUnidad.unidad;
  }

  /// Indica si el producto se vende por cajas.
  bool get vendePorCaja => tipoUnidad == TipoUnidad.caja;

  /// Indica si el producto se vende por libra.
  bool get vendePorLibra => tipoUnidad == TipoUnidad.libra;

  const Producto({
    required this.id,
    required this.codigo,
    required this.nombre,
    this.descripcion,
    this.supplierId,
    this.inicio,
    this.entrada,
    required this.precioVenta,
    this.precioCosto,
    this.precioUSD,
    this.stockActual,
    this.stockMinimo,
    this.unidadesPorCaja,
    this.precioCaja,
    this.unidad,
    this.activo = true,
    this.fechaCreacion,
    this.fechaActualizacion,
    this.merma,
    this.venta,
    this.imagenPath,
  });

  bool get tieneStockBajo => stockActual != null && stockMinimo != null && stockActual! <= stockMinimo! && stockMinimo! > 0;
  bool get tieneStock => stockActual != null && stockActual! > 0;

  /// Precio mayorista por unidad cuando se vende por cajas.
  int get precioCajaEfectivo => precioCaja ?? precioVenta;

  Producto copyWith({
    String? id,
    String? codigo,
    String? nombre,
    String? descripcion,
    String? supplierId,
    int? inicio,
    int? entrada,
    int? precioVenta,
    int? precioCosto,
    double? precioUSD,
    int? stockActual,
    int? stockMinimo,
    int? unidadesPorCaja,
    int? precioCaja,
    String? unidad,
    bool? activo,
    DateTime? fechaCreacion,
    DateTime? fechaActualizacion,
    int? merma,
    int? venta,
    String? imagenPath,
  }) {
    return Producto(
      id: id ?? this.id,
      codigo: codigo ?? this.codigo,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
      supplierId: supplierId ?? this.supplierId,
      inicio: inicio ?? this.inicio,
      entrada: entrada ?? this.entrada,
      precioVenta: precioVenta ?? this.precioVenta,
      precioCosto: precioCosto ?? this.precioCosto,
      precioUSD: precioUSD ?? this.precioUSD,
      stockActual: stockActual ?? this.stockActual,
      stockMinimo: stockMinimo ?? this.stockMinimo,
      unidadesPorCaja: unidadesPorCaja ?? this.unidadesPorCaja,
      precioCaja: precioCaja ?? this.precioCaja,
      unidad: unidad ?? this.unidad,
      activo: activo ?? this.activo,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
      fechaActualizacion: fechaActualizacion ?? this.fechaActualizacion,
      merma: merma ?? this.merma,
      venta: venta ?? this.venta,
      imagenPath: imagenPath ?? this.imagenPath,
    );
  }

  @override
  List<Object?> get props => [
        id,
        codigo,
        nombre,
        descripcion,
        supplierId,
        inicio,
        entrada,
        precioVenta,
        precioCosto,
        precioUSD,
        stockActual,
        stockMinimo,
        unidadesPorCaja,
        precioCaja,
        unidad,
        activo,
        fechaCreacion,
        fechaActualizacion,
        merma,
        venta,
        imagenPath,
      ];
}
