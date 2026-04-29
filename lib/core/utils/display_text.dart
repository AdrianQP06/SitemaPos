// Utilidades para no mostrar al usuario ids técnicos (UUID, etc.) aunque
// existan en el modelo.

final RegExp _uuidRegex = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

/// `true` si [s] parece un UUID (formato típico de id local) u otro id opaco
/// que no debe mostrarse como texto legible.
bool isOpaqueTechnicalId(String? s) {
  if (s == null) return true;
  final t = s.trim();
  if (t.isEmpty) return true;
  return _uuidRegex.hasMatch(t);
}

/// Código/SKU para mostrar en listas y tarjetas: `null` si es id técnico.
String? productCodeForDisplay(String? codigo) {
  if (codigo == null || isOpaqueTechnicalId(codigo)) return null;
  final c = codigo.trim();
  // SKU interno autogenerado por servidor/cliente: no mostrar al usuario final.
  if (c.toUpperCase().startsWith('AUTO-')) return null;
  return c;
}

/// Etiqueta de producto en carrito, ticket y listados (nunca muestra UUID).
String cartLineProductLabel({
  String? nombreProducto,
  String? codigoProducto,
}) {
  final n = nombreProducto?.trim();
  if (n != null && n.isNotEmpty) return n;
  final code = productCodeForDisplay(codigoProducto);
  if (code != null && code.isNotEmpty) return code;
  return 'Producto';
}
