import 'package:equatable/equatable.dart';

/// Entidad que representa una tienda o punto de venta.
class Tienda extends Equatable {
  final String id;
  final String nombre;
  final String? codigo;

  const Tienda({
    required this.id,
    required this.nombre,
    this.codigo,
  });

  @override
  List<Object?> get props => [id, nombre, codigo];
}
