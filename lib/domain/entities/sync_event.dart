import 'dart:convert';

/// Tipos de evento que se envían al servidor.
class SyncEventTipo {
  static const String saleCreated         = 'SALE_CREATED';
  static const String productAddedToCart  = 'PRODUCT_ADDED_TO_CART';
  static const String saleCompleted       = 'SALE_COMPLETED';
  static const String productCreated      = 'PRODUCT_CREATED';
  static const String productUpdated      = 'PRODUCT_UPDATED';
  static const String productDeleted      = 'PRODUCT_DELETED';
}

/// Evento en la cola de sincronización local.
class SyncEvent {
  final String id;
  final String tipo;
  final Map<String, dynamic> payload;
  final int tsCliente;
  final bool sincronizado;
  final int intentos;
  final String createdAt;

  const SyncEvent({
    required this.id,
    required this.tipo,
    required this.payload,
    required this.tsCliente,
    this.sincronizado = false,
    this.intentos = 0,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'tipo': tipo,
        'payload': jsonEncode(payload),
        'ts_cliente': tsCliente,
        'sincronizado': sincronizado ? 1 : 0,
        'intentos': intentos,
        'created_at': createdAt,
      };

  factory SyncEvent.fromJson(Map<String, dynamic> map) => SyncEvent(
        id: map['id'] as String,
        tipo: map['tipo'] as String,
        payload: jsonDecode(map['payload'] as String) as Map<String, dynamic>,
        tsCliente: map['ts_cliente'] as int,
        sincronizado: (map['sincronizado'] as int) == 1,
        intentos: map['intentos'] as int? ?? 0,
        createdAt: map['created_at'] as String,
      );
}
