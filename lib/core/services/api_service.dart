import 'dart:convert';

import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../../domain/entities/index.dart';

/// Resultado de un intento de sincronización batch.
class SyncBatchResult {
  final bool ok;
  final List<String> aceptados;
  final List<String> rechazados;
  final String? error;

  const SyncBatchResult({
    required this.ok,
    this.aceptados = const [],
    this.rechazados = const [],
    this.error,
  });
}

/// Servicio HTTP para comunicación con el backend remoto.
/// Genera JWTs firmados con el secreto compartido.
class ApiService {
  static const Duration _timeout = Duration(seconds: 15);
  static const String _tag = '🌐 ApiService';

  String? _deviceJwt;
  String? _adminJwt;

  // ────────────────────────────────────────────────────────────────────
  // Generación de tokens
  // ────────────────────────────────────────────────────────────────────

  String _getDeviceJwt() {
    if (_deviceJwt == null) {
      _deviceJwt = JWT(
        {
          'sub': AppConfig.deviceId,
          'storeId': AppConfig.storeId,
          'typ': 'device',
        },
      ).sign(
        SecretKey(AppConfig.jwtSecret),
        expiresIn: const Duration(days: 365),
      );
      debugPrint('$_tag JWT de dispositivo generado (deviceId=${AppConfig.deviceId}, storeId=${AppConfig.storeId})');
    }
    return _deviceJwt!;
  }

  String _getAdminJwt() {
    if (_adminJwt == null) {
      _adminJwt = JWT(
        {
          'sub': 'static-admin',
          'storeId': AppConfig.storeId,
          'role': 'ADMIN',
          'typ': 'user',
        },
      ).sign(
        SecretKey(AppConfig.jwtSecret),
        expiresIn: const Duration(days: 365),
      );
      debugPrint('$_tag JWT de admin generado (storeId=${AppConfig.storeId})');
    }
    return _adminJwt!;
  }

  Map<String, String> get _deviceHeaders => {
        'Authorization': 'Bearer ${_getDeviceJwt()}',
        'Content-Type': 'application/json',
      };

  Map<String, String> get _adminHeaders => {
        'Authorization': 'Bearer ${_getAdminJwt()}',
        'Content-Type': 'application/json',
      };

  // ────────────────────────────────────────────────────────────────────
  // Helpers de log
  // ────────────────────────────────────────────────────────────────────

  void _logRequest(String method, String url, {String? body}) {
    debugPrint('$_tag ▶ $method $url');
    if (body != null) {
      final preview = body.length > 800 ? '${body.substring(0, 800)}…' : body;
      debugPrint('$_tag   body: $preview');
    }
  }

  void _logResponse(String method, String url, int status, String body) {
    final ok = status >= 200 && status < 300;
    final icon = ok ? '✅' : '❌';
    debugPrint('$_tag $icon $method $url → HTTP $status');
    if (!ok || body.length < 1200) {
      final preview = body.length > 800 ? '${body.substring(0, 800)}…' : body;
      debugPrint('$_tag   response: $preview');
    }
  }

  void _logError(String method, String url, Object error, StackTrace? st) {
    debugPrint('$_tag 💥 $method $url → excepción: $error\n$st');
  }

  // ────────────────────────────────────────────────────────────────────
  // Sincronización de eventos (ventas y productos)
  // ────────────────────────────────────────────────────────────────────

  /// Envía un lote de eventos al servidor.
  /// Todos los eventos de una venta DEBEN ir en el mismo llamado.
  Future<SyncBatchResult> postSyncBatch(List<SyncEvent> eventos) async {
    if (eventos.isEmpty) return const SyncBatchResult(ok: true);

    final tiposResumen = eventos.map((e) => e.tipo).join(', ');
    debugPrint('$_tag postSyncBatch → ${eventos.length} evento(s): $tiposResumen');

    final bodyMap = {
      'deviceId': AppConfig.deviceId,
      'storeId': AppConfig.storeId,
      'lastSyncTimestamp': DateTime.now().millisecondsSinceEpoch,
      'events': eventos
          .map((e) => {
                'id': e.id,
                'type': e.tipo,
                'timestamp': e.tsCliente,
                'payload': e.payload,
              })
          .toList(),
    };
    final body = jsonEncode(bodyMap);

    _logRequest('POST', AppConfig.syncBatchUrl, body: body);

    try {
      final sw = Stopwatch()..start();
      final response = await http
          .post(
            Uri.parse(AppConfig.syncBatchUrl),
            headers: _deviceHeaders,
            body: body,
          )
          .timeout(_timeout);
      sw.stop();

      _logResponse('POST', AppConfig.syncBatchUrl, response.statusCode, response.body);
      debugPrint('$_tag   tiempo: ${sw.elapsedMilliseconds} ms');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final processed = (data['processed'] as List<dynamic>? ?? [])
            .cast<Map<String, dynamic>>();

        final aceptados = processed
            .where((e) => e['status'] == 'ACCEPTED' || e['skipped'] == true)
            .map((e) => e['clientEventId'] as String)
            .toList();
        final rechazados = processed
            .where((e) => e['status'] == 'REJECTED')
            .map((e) => e['clientEventId'] as String)
            .toList();

        if (rechazados.isNotEmpty) {
          for (final e in processed.where((e) => e['status'] == 'REJECTED')) {
            debugPrint('$_tag ⚠️  REJECTED clientEventId=${e['clientEventId']} '
                'fraudReason=${e['fraudReason']} '
                'correctionNote=${e['correctionNote']}');
          }
        }

        debugPrint('$_tag   aceptados=${aceptados.length}, rechazados=${rechazados.length}');
        return SyncBatchResult(ok: true, aceptados: aceptados, rechazados: rechazados);
      } else {
        final errorBody = response.body;
        debugPrint('$_tag ❌ postSyncBatch HTTP ${response.statusCode}: $errorBody');
        return SyncBatchResult(
          ok: false,
          error: 'HTTP ${response.statusCode}: $errorBody',
        );
      }
    } on Exception catch (e, st) {
      _logError('POST', AppConfig.syncBatchUrl, e, st);
      return SyncBatchResult(ok: false, error: e.toString());
    }
  }

  // ────────────────────────────────────────────────────────────────────
  // Catálogo de productos del servidor
  // ────────────────────────────────────────────────────────────────────

  /// Descarga la lista completa de productos del servidor.
  Future<List<Map<String, dynamic>>> obtenerProductosServidor() async {
    final url = AppConfig.productsCatalogUrl;
    debugPrint('$_tag obtenerProductosServidor');
    _logRequest('GET', url);
    try {
      final sw = Stopwatch()..start();
      final response = await http
          .get(Uri.parse(url), headers: _adminHeaders)
          .timeout(_timeout);
      sw.stop();

      _logResponse(
          'GET', url, response.statusCode, response.body);
      debugPrint('$_tag   tiempo: ${sw.elapsedMilliseconds} ms');

      const maxLogCatalogo = 12000;
      final cuerpo = response.body;
      final cuerpoLog = cuerpo.length > maxLogCatalogo
          ? '${cuerpo.substring(0, maxLogCatalogo)}… [truncado, ${cuerpo.length} caracteres]'
          : cuerpo;
      debugPrint('$_tag   respuesta servidor GET catálogo productos: $cuerpoLog');

      if (response.statusCode != 200) return [];
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final products = (data['products'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>();
      debugPrint('$_tag   productos en servidor: ${products.length}');
      return products;
    } on Exception catch (e, st) {
      _logError('GET', url, e, st);
      return [];
    }
  }

  /// Descarga la lista de productos del servidor y devuelve los mapeos
  /// [localId → serverId] que coincidan por SKU o nombre.
  Future<List<Map<String, String>>> obtenerMapeoProductos(
    List<Producto> productosLocales,
  ) async {
    final url = AppConfig.productsCatalogUrl;
    debugPrint('$_tag obtenerMapeoProductos → ${productosLocales.length} productos locales');
    _logRequest('GET', url);

    try {
      final sw = Stopwatch()..start();
      final response = await http
          .get(Uri.parse(url), headers: _adminHeaders)
          .timeout(_timeout);
      sw.stop();

      _logResponse('GET', url, response.statusCode, response.body);
      debugPrint('$_tag   tiempo: ${sw.elapsedMilliseconds} ms');

      if (response.statusCode != 200) {
        debugPrint('$_tag ❌ obtenerMapeoProductos falló HTTP ${response.statusCode}: ${response.body}');
        return [];
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final serverProducts = (data['products'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>();

      debugPrint('$_tag   productos en servidor: ${serverProducts.length}');

      final mapeos = <Map<String, String>>[];
      for (final local in productosLocales) {
        final match = serverProducts.firstWhere(
          (sp) =>
              sp['sku'] == local.codigo ||
              (sp['name'] as String).toLowerCase() ==
                  local.nombre.toLowerCase(),
          orElse: () => {},
        );
        if (match.isNotEmpty) {
          mapeos.add({
            'local_id': local.id,
            'server_id': match['id'] as String,
            'server_sku': match['sku'] as String,
          });
          debugPrint('$_tag   ✔ mapeado "${local.nombre}" → server_id=${match['id']}');
        } else {
          debugPrint('$_tag   ✘ sin mapeo para "${local.nombre}" (sku=${local.codigo})');
        }
      }

      debugPrint('$_tag   total mapeados: ${mapeos.length}/${productosLocales.length}');
      return mapeos;
    } on Exception catch (e, st) {
      _logError('GET', url, e, st);
      return [];
    }
  }

  /// Crea un producto en el servidor y devuelve el server_id si tuvo éxito.
  Future<String?> crearProductoEnServidor(Map<String, dynamic> payload) async {
    final body = jsonEncode(payload);
    _logRequest('POST', AppConfig.productsUrl, body: body);

    try {
      final sw = Stopwatch()..start();
      final response = await http
          .post(
            Uri.parse(AppConfig.productsUrl),
            headers: _adminHeaders,
            body: body,
          )
          .timeout(_timeout);
      sw.stop();

      _logResponse('POST', AppConfig.productsUrl, response.statusCode, response.body);
      debugPrint('$_tag   tiempo: ${sw.elapsedMilliseconds} ms');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final serverId =
            (data['product'] as Map<String, dynamic>?)?['id'] as String?;
        debugPrint('$_tag ✅ producto creado en servidor → server_id=$serverId');
        return serverId;
      }

      if (response.statusCode == 400 || response.statusCode == 422) {
        debugPrint('$_tag ❌ crearProductoEnServidor INVALID BODY (${response.statusCode}): ${response.body}');
        debugPrint('$_tag    payload enviado: $payload');
      } else {
        debugPrint('$_tag ❌ crearProductoEnServidor HTTP ${response.statusCode}: ${response.body}');
      }
      return null;
    } on Exception catch (e, st) {
      _logError('POST', AppConfig.productsUrl, e, st);
      return null;
    }
  }

  /// Actualiza un producto en el servidor.
  /// En éxito (HTTP 200) devuelve el JSON decodificado (p. ej. `{"product":{...,"active":...}}`).
  Future<Map<String, dynamic>?> actualizarProductoEnServidor(
      String serverId, Map<String, dynamic> payload) async {
    final url = '${AppConfig.productsUrl}/$serverId';
    final body = jsonEncode(payload);
    _logRequest('PATCH', url, body: body);

    try {
      final sw = Stopwatch()..start();
      final response = await http
          .patch(Uri.parse(url), headers: _adminHeaders, body: body)
          .timeout(_timeout);
      sw.stop();

      _logResponse('PATCH', url, response.statusCode, response.body);
      debugPrint('$_tag   tiempo: ${sw.elapsedMilliseconds} ms');

      if (response.statusCode == 200) {
        debugPrint('$_tag ✅ producto actualizado en servidor server_id=$serverId');
        return jsonDecode(response.body) as Map<String, dynamic>;
      }

      if (response.statusCode == 400 || response.statusCode == 422) {
        debugPrint('$_tag ❌ actualizarProductoEnServidor INVALID BODY (${response.statusCode}): ${response.body}');
        debugPrint('$_tag    payload enviado: $payload');
      } else {
        debugPrint('$_tag ❌ actualizarProductoEnServidor HTTP ${response.statusCode}: ${response.body}');
      }
      return null;
    } on Exception catch (e, st) {
      _logError('PATCH', url, e, st);
      return null;
    }
  }

  /// Registra consumo de dueño (owner sale) en el servidor.
  /// Llama POST /api/admin/owner-sales/create
  Future<bool> crearOwnerSale({
    required String owner,
    required List<Map<String, dynamic>> lines,
  }) async {
    final url = '${AppConfig.baseUrl}/api/admin/owner-sales/create';
    final body = jsonEncode({
      'owner': owner,
      'lines': lines,
    });
    _logRequest('POST', url, body: body);

    try {
      final sw = Stopwatch()..start();
      final response = await http
          .post(
            Uri.parse(url),
            headers: _adminHeaders,
            body: body,
          )
          .timeout(_timeout);
      sw.stop();

      _logResponse('POST', url, response.statusCode, response.body);
      debugPrint('$_tag   tiempo: ${sw.elapsedMilliseconds} ms');

      if (response.statusCode == 200 || response.statusCode == 201) {
        debugPrint('$_tag ✅ owner sale registrado: owner=$owner, items=${lines.length}');
        return true;
      }

      debugPrint('$_tag ❌ crearOwnerSale HTTP ${response.statusCode}: ${response.body}');
      return false;
    } on Exception catch (e, st) {
      _logError('POST', url, e, st);
      return false;
    }
  }
}
