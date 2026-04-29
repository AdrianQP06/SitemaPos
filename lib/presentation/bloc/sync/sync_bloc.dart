import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/services/api_service.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../data/datasources/sync_queue_datasource.dart';
import '../../../domain/entities/producto.dart';
import '../../../domain/entities/sync_event.dart' as domain;

// ──────────────────────────────────────────────────────────────────────────────
// Eventos del BLoC
// ──────────────────────────────────────────────────────────────────────────────

abstract class SyncBlocEvent extends Equatable {
  const SyncBlocEvent();
  @override
  List<Object?> get props => [];
}

/// Despacha todos los eventos pendientes en la cola.
class DispatchPendingSync extends SyncBlocEvent {
  const DispatchPendingSync();
}

/// Disparado por [ConnectivityService] al recuperar red.
class NetworkConnected extends SyncBlocEvent {
  const NetworkConnected();
}

/// Disparado por [ConnectivityService] al perder red.
class NetworkDisconnected extends SyncBlocEvent {
  const NetworkDisconnected();
}

/// Solicita mapeo de productos con el catálogo del servidor.
class SyncProductCatalog extends SyncBlocEvent {
  final List<Producto> productosLocales;
  const SyncProductCatalog(this.productosLocales);
  @override
  List<Object?> get props => [productosLocales];
}

/// Solicita un pull inmediato del catálogo desde el servidor.
/// Útil cuando el usuario entra a la página de inventario.
class PullProductosServidor extends SyncBlocEvent {
  const PullProductosServidor();
}

/// Evento interno: se completó el pull de productos desde el servidor.
class _ProductosPulladosEvento extends SyncBlocEvent {
  final int cambios;
  const _ProductosPulladosEvento(this.cambios);
  @override
  List<Object?> get props => [cambios];
}

// ──────────────────────────────────────────────────────────────────────────────
// Estados
// ──────────────────────────────────────────────────────────────────────────────

abstract class SyncState extends Equatable {
  final int pendientes;
  const SyncState({this.pendientes = 0});
  @override
  List<Object?> get props => [pendientes];
}

/// Sin conexión o no iniciado.
class SyncOffline extends SyncState {
  const SyncOffline({super.pendientes});
}

/// Conectado, sin pendientes.
class SyncIdle extends SyncState {
  const SyncIdle({super.pendientes});
}

/// Hay eventos pendientes por enviar.
class SyncPending extends SyncState {
  const SyncPending({required super.pendientes});
}

/// Enviando al servidor.
class SyncSyncing extends SyncState {
  const SyncSyncing({super.pendientes});
}

/// Última sincronización exitosa.
class SyncSuccess extends SyncState {
  final DateTime lastSync;
  const SyncSuccess({required this.lastSync, super.pendientes});
  @override
  List<Object?> get props => [lastSync, pendientes];
}

/// Error en la última sincronización.
class SyncErrorState extends SyncState {
  final String message;
  const SyncErrorState({required this.message, super.pendientes});
  @override
  List<Object?> get props => [message, pendientes];
}

/// Se descargaron productos nuevos desde el servidor.
class SyncProductosPullados extends SyncState {
  final int insertados;
  const SyncProductosPullados({required this.insertados, super.pendientes});
  @override
  List<Object?> get props => [insertados, pendientes];
}

// ──────────────────────────────────────────────────────────────────────────────
// BLoC
// ──────────────────────────────────────────────────────────────────────────────

class SyncBloc extends Bloc<SyncBlocEvent, SyncState> {
  final SyncQueueDatasource _queue;
  final ApiService _api;
  final ConnectivityService _connectivity;

  StreamSubscription<bool>? _connectivitySub;

  SyncBloc({
    required SyncQueueDatasource queue,
    required ApiService api,
    required ConnectivityService connectivity,
  })  : _queue = queue,
        _api = api,
        _connectivity = connectivity,
        super(const SyncOffline()) {
    on<DispatchPendingSync>(_onDispatch);
    on<NetworkConnected>(_onNetworkConnected);
    on<NetworkDisconnected>(_onNetworkDisconnected);
    on<SyncProductCatalog>(_onSyncProductCatalog);
    on<PullProductosServidor>(_onPullProductosServidor);
    on<_ProductosPulladosEvento>(_onProductosPullados);

    _connectivitySub = _connectivity.onConnectivityChanged.listen((connected) {
      add(connected ? const NetworkConnected() : const NetworkDisconnected());
    });

    _connectivity.verificar().then((connected) {
      if (connected) add(const NetworkConnected());
    });
  }

  static const String _tag = '🔄 SyncBloc';

  Future<void> _onNetworkConnected(
      NetworkConnected event, Emitter<SyncState> emit) async {
    final pendientes = await _queue.contarPendientes();
    debugPrint('$_tag Red disponible. Pendientes en cola: $pendientes');
    if (pendientes > 0) {
      emit(SyncPending(pendientes: pendientes));
      add(const DispatchPendingSync());
    } else {
      emit(const SyncIdle());
    }
    // Pull de productos en segundo plano (no bloquea el push de pendientes)
    _jalarProductosServidor();
  }

  /// Handler para pull manual solicitado desde una página.
  Future<void> _onPullProductosServidor(
      PullProductosServidor event, Emitter<SyncState> emit) async {
    final tieneRed = await _connectivity.verificar();
    if (!tieneRed) {
      debugPrint('$_tag PullProductosServidor: sin red, omitido');
      return;
    }
    _jalarProductosServidor();
  }

  /// Descarga el catálogo del servidor, inserta nuevos y actualiza existentes.
  void _jalarProductosServidor() async {
    try {
      debugPrint('$_tag 📥 Pull de productos desde servidor...');
      final serverProducts = await _api.obtenerProductosServidor();
      if (serverProducts.isEmpty) {
        debugPrint('$_tag 📥 Servidor sin productos en catálogo');
        return;
      }
      final cambios =
          await _queue.sincronizarProductosDesdeServidor(serverProducts);
      debugPrint(
          '$_tag 📥 Pull completado: ${serverProducts.length} del servidor, $cambios cambios locales');
      // Notificar siempre que el servidor tenga productos (puede haber cambios de stock)
      if (!isClosed) {
        add(_ProductosPulladosEvento(cambios));
      }
    } catch (e, st) {
      debugPrint('$_tag 📥 Pull error: $e\n$st');
    }
  }

  Future<void> _onProductosPullados(
      _ProductosPulladosEvento event, Emitter<SyncState> emit) async {
    final pendientes = await _queue.contarPendientes();
    emit(SyncProductosPullados(
        insertados: event.cambios, pendientes: pendientes));
  }

  Future<void> _onNetworkDisconnected(
      NetworkDisconnected event, Emitter<SyncState> emit) async {
    final pendientes = await _queue.contarPendientes();
    debugPrint('$_tag Red perdida. Pendientes en cola: $pendientes');
    emit(SyncOffline(pendientes: pendientes));
  }

  Future<void> _onDispatch(
      DispatchPendingSync event, Emitter<SyncState> emit) async {
    final tieneRed = await _connectivity.verificar();
    if (!tieneRed) {
      final p = await _queue.contarPendientes();
      debugPrint('$_tag DispatchPendingSync: sin red, $p eventos quedan pendientes');
      emit(SyncOffline(pendientes: p));
      return;
    }

    final pendientes = await _queue.obtenerPendientes();
    if (pendientes.isEmpty) {
      debugPrint('$_tag DispatchPendingSync: cola vacía, nada que enviar');
      emit(const SyncIdle());
      return;
    }

    debugPrint('$_tag DispatchPendingSync: iniciando con ${pendientes.length} evento(s)');
    emit(SyncSyncing(pendientes: pendientes.length));

    final ventaEventos = _agruparPorVenta(pendientes);
    final otrosEventos = pendientes
        .where((e) =>
            e.tipo == domain.SyncEventTipo.productCreated ||
            e.tipo == domain.SyncEventTipo.productUpdated ||
            e.tipo == domain.SyncEventTipo.productDeleted)
        .toList();

    debugPrint('$_tag   grupos de venta: ${ventaEventos.length}, eventos de producto: ${otrosEventos.length}');

    final idsProcessed = <String>[];
    bool huboError = false;

    // ── 1. PRODUCTOS PRIMERO (para que los server IDs estén disponibles
    //       antes de enviar las ventas que los referencian) ─────────────
    for (final e in otrosEventos) {
      try {
        if (e.tipo == domain.SyncEventTipo.productCreated) {
          final basePayload = Map<String, dynamic>.from(e.payload);
          basePayload.remove('localId');
          final serverId = await _api.crearProductoEnServidor(basePayload);
          if (serverId != null) {
            final localId = e.payload['localId'] as String? ?? e.id;
            final sku = e.payload['sku'] as String? ?? '';
            await _queue.guardarMapeoProducto(
              localId: localId,
              serverId: serverId,
              serverSku: sku,
            );
            idsProcessed.add(e.id);
            debugPrint('$_tag   ✅ PRODUCT_CREATED → serverId=$serverId');
          } else {
            huboError = true;
            await _queue.incrementarIntentos(e.id);
            debugPrint('$_tag   ❌ PRODUCT_CREATED falló (sin serverId)');
          }
        } else if (e.tipo == domain.SyncEventTipo.productUpdated) {
          final localId = e.payload['localId'] as String? ?? '';
          final serverId = e.payload['serverId'] as String? ??
              await _queue.obtenerServerId(localId);
          if (serverId != null) {
            final basePayload = Map<String, dynamic>.from(e.payload);
            basePayload.remove('localId');
            basePayload.remove('serverId');
            final respJson =
                await _api.actualizarProductoEnServidor(serverId, basePayload);
            if (respJson != null) {
              await _queue.aplicarRespuestaPatchProductoServidor(respJson);
              idsProcessed.add(e.id);
              debugPrint('$_tag   ✅ PRODUCT_UPDATED → serverId=$serverId');
              if (!isClosed) {
                add(const _ProductosPulladosEvento(0));
              }
            } else {
              huboError = true;
              await _queue.incrementarIntentos(e.id);
              debugPrint('$_tag   ❌ PRODUCT_UPDATED falló serverId=$serverId');
            }
          } else {
            // Sin serverId aún (producto creado offline sin mapeo todavía)
            idsProcessed.add(e.id);
            debugPrint('$_tag   ⚠️ PRODUCT_UPDATED sin serverId para localId=$localId, descartado');
          }
        } else if (e.tipo == domain.SyncEventTipo.productDeleted) {
          idsProcessed.add(e.id);
          debugPrint('$_tag   ⏭️ PRODUCT_DELETED (no soportado aún) localId=${e.payload['localId']}');
        }
      } catch (err) {
        debugPrint('$_tag   💥 error en evento ${e.tipo} ${e.id}: $err');
        huboError = true;
        await _queue.incrementarIntentos(e.id);
      }
    }

    // ── 2. VENTAS (después de productos, para usar los server IDs recién
    //       obtenidos). Re-resolvemos productId antes de cada envío. ────
    for (final entry in ventaEventos.entries) {
      // Re-resolver productId y sku para cada PRODUCT_ADDED_TO_CART.
      // Reglas:
      //   • Si hay mapeo → productId = cuid servidor, sku = server_sku real
      //   • Si NO hay mapeo → re-encolar PRODUCT_CREATED y SALTAR esta venta.
      //     No se envía con UUID como SKU porque el servidor lo rechazará.
      //     En el próximo ciclo el PRODUCT_CREATED ya tendrá el cuid correcto.
      bool saltarVenta = false;
      final eventosResueltos = <domain.SyncEvent>[];

      for (final e in entry.value) {
        if (e.tipo != domain.SyncEventTipo.productAddedToCart) {
          eventosResueltos.add(e);
          continue;
        }

        final localProdId = e.payload['localProductId'] as String?;
        final payloadActualizado = Map<String, dynamic>.from(e.payload);

        if (localProdId != null) {
          final mapeo = await _queue.obtenerMapeoCompleto(localProdId);
          if (mapeo != null) {
            payloadActualizado['productId'] = mapeo['server_id'];
            payloadActualizado['sku']       = mapeo['server_sku'];
            debugPrint('$_tag   🔑 resuelto: $localProdId → id=${mapeo['server_id']} sku=${mapeo['server_sku']}');
          } else {
            // Sin mapeo: re-encolar PRODUCT_CREATED y posponer toda la venta.
            await _queue.reencolarProductoSinMapeo(localProdId);
            saltarVenta = true;
            debugPrint('$_tag   ⏳ sin mapeo para $localProdId → re-encolado PRODUCT_CREATED, venta pospuesta');
            break;
          }
        }

        eventosResueltos.add(domain.SyncEvent(
          id: e.id,
          tipo: e.tipo,
          payload: payloadActualizado,
          tsCliente: e.tsCliente,
          sincronizado: e.sincronizado,
          intentos: e.intentos,
          createdAt: e.createdAt,
        ));
      }

      if (saltarVenta) {
        // Dejar los eventos de esta venta pendientes para el próximo ciclo.
        for (final e in entry.value) {
          await _queue.incrementarIntentos(e.id);
        }
        huboError = true;
        continue;
      }

      debugPrint('$_tag   enviando batch venta saleId=${entry.key} (${eventosResueltos.length} eventos)');
      final result = await _api.postSyncBatch(eventosResueltos);
      if (result.ok) {
        // Solo marcar como sincronizados los ACEPTADOS.
        // Los rechazados se mantienen pendientes para reintento.
        idsProcessed.addAll(result.aceptados);
        if (result.rechazados.isNotEmpty) {
          huboError = true;
          debugPrint('$_tag   ⚠️ batch venta — aceptados=${result.aceptados.length}, rechazados=${result.rechazados.length} (se reintentarán)');
          for (final rejId in result.rechazados) {
            final ev = entry.value.firstWhere((e) => e.id == rejId, orElse: () => entry.value.first);
            await _queue.incrementarIntentos(ev.id);
          }
        } else {
          debugPrint('$_tag   ✅ batch venta OK — aceptados=${result.aceptados.length}');
        }
      } else {
        huboError = true;
        debugPrint('$_tag   ❌ batch venta FALLÓ saleId=${entry.key}: ${result.error}');
        for (final e in entry.value) {
          await _queue.incrementarIntentos(e.id);
        }
      }
    }

    if (idsProcessed.isNotEmpty) {
      await _queue.marcarSincronizados(idsProcessed);
      debugPrint('$_tag   marcados como sincronizados: ${idsProcessed.length}');
    }

    final restantes = await _queue.contarPendientes();
    debugPrint('$_tag DispatchPendingSync completado. Restantes: $restantes, huboError: $huboError');

    if (huboError) {
      final limpiados = await _queue.limpiarIntentosExcesivos(maxIntentos: 2);
      if (limpiados > 0) {
        debugPrint('$_tag   🧹 limpiados $limpiados eventos con intentos excesivos');
      }
    }

    if (restantes > 0) {
      // Reintento automático:
      // • Procesamos algo este ciclo → retry rápido en 3 s (ventas que
      //   esperaban PRODUCT_CREATED ya tienen su mapeo).
      // • Nada procesado (todo falló) → retry largo en 30 s para no saturar
      //   el servidor y dar tiempo a que se resuelva el error.
      final delay = idsProcessed.isNotEmpty
          ? const Duration(seconds: 3)
          : const Duration(seconds: 30);
      debugPrint('$_tag   🔁 hay $restantes pendientes, reintentando en ${delay.inSeconds} s...');
      Future.delayed(delay, () {
        if (!isClosed) add(const DispatchPendingSync());
      });
    }

    if (huboError && restantes > 0) {
      emit(SyncErrorState(
          message: 'Sin sincronizar (ver logcat para detalles)',
          pendientes: restantes));
    } else {
      emit(SyncSuccess(lastSync: DateTime.now(), pendientes: restantes));
      if (restantes == 0) emit(const SyncIdle());
    }
  }

  Future<void> _onSyncProductCatalog(
      SyncProductCatalog event, Emitter<SyncState> emit) async {
    final tieneRed = await _connectivity.verificar();
    if (!tieneRed) {
      debugPrint('$_tag SyncProductCatalog: sin red, omitido');
      return;
    }

    debugPrint('$_tag SyncProductCatalog: obteniendo mapeo para ${event.productosLocales.length} productos');
    try {
      final mapeos = await _api.obtenerMapeoProductos(event.productosLocales);
      if (mapeos.isNotEmpty) {
        await _queue.guardarMapeos(mapeos);
        debugPrint('$_tag SyncProductCatalog: ${mapeos.length} mapeos guardados');
      } else {
        debugPrint('$_tag SyncProductCatalog: sin coincidencias con el catálogo del servidor');
      }
    } catch (e, st) {
      debugPrint('$_tag SyncProductCatalog error: $e\n$st');
    }
  }

  /// Agrupa los eventos de venta por saleId para enviarlos en el mismo POST.
  Map<String, List<domain.SyncEvent>> _agruparPorVenta(
      List<domain.SyncEvent> eventos) {
    final mapa = <String, List<domain.SyncEvent>>{};
    for (final e in eventos) {
      if (e.tipo == domain.SyncEventTipo.saleCreated ||
          e.tipo == domain.SyncEventTipo.productAddedToCart ||
          e.tipo == domain.SyncEventTipo.saleCompleted) {
        final saleId = e.payload['saleId'] as String? ?? e.id;
        mapa.putIfAbsent(saleId, () => []).add(e);
      }
    }
    return mapa;
  }

  @override
  Future<void> close() {
    _connectivitySub?.cancel();
    return super.close();
  }
}
