import '../../domain/entities/index.dart';

/// Modelo de datos para Tienda (mapeo con base de datos).
class TiendaModel extends Tienda {
  const TiendaModel({
    required super.id,
    required super.nombre,
    super.codigo,
  });

  factory TiendaModel.fromJson(Map<String, dynamic> json) {
    return TiendaModel(
      id: json['id'] as String,
      nombre: json['nombre'] as String,
      codigo: json['codigo'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'codigo': codigo,
    };
  }
}
