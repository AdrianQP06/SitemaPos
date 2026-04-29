import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../core/di/index.dart';
import '../../../core/services/index.dart';
import '../../../data/datasources/index.dart';
import '../../../domain/entities/index.dart';
import '../../../domain/usecases/index.dart';
import '../../bloc/sync/sync_bloc.dart';

part 'venta_event.dart';
part 'venta_state.dart';

class VentaBloc extends Bloc<VentaEvent, VentaState> {
  final CrearVentaUseCase crearVentaUseCase;
  final ActualizarVentaUseCase actualizarVentaUseCase;
  final GetVentasUseCase getVentasUseCase;
  final EliminarVentaUseCase eliminarVentaUseCase;
  final GetSiguienteNumeroVentaUseCase getSiguienteNumeroVentaUseCase;
  final GetVentasPorFechaUseCase getVentasPorFechaUseCase;
  final ApiService _api;

  VentaBloc({
    required this.crearVentaUseCase,
    required this.actualizarVentaUseCase,
    required this.getVentasUseCase,
    required this.eliminarVentaUseCase,
    required this.getSiguienteNumeroVentaUseCase,
    required this.getVentasPorFechaUseCase,
    ApiService? api,
  })  : _api = api ?? sl<ApiService>(),
        super(VentaInitial()) {
    on<LoadVentas>(_onLoadVentas);
    on<LoadVentasPorFecha>(_onLoadVentasPorFecha);
    on<CreateVenta>(_onCreateVenta);
    on<ConfirmarVenta>(_onConfirmarVenta);
    on<DeleteVenta>(_onDeleteVenta);
    on<UpdateVentaCompleta>(_onUpdateVentaCompleta);
  }

  Future<void> _onLoadVentas(LoadVentas event, Emitter<VentaState> emit) async {
    emit(VentaLoading());
    try {
      final ventas = await getVentasUseCase(
        origenStock: event.origenStock,
        origenTiendaId: event.origenTiendaId,
      );
      emit(VentaLoaded(ventas: ventas));
    } catch (e, st) {
      log('VentaBloc.LoadVentas error: $e', stackTrace: st, level: 1000);
      emit(VentaError(message: e.toString()));
    }
  }

  Future<void> _onLoadVentasPorFecha(
      LoadVentasPorFecha event, Emitter<VentaState> emit) async {
    emit(VentaLoading());
    try {
      final ventas = await getVentasPorFechaUseCase(
        event.inicio,
        event.fin,
        origenStock: event.origenStock,
        origenTiendaId: event.origenTiendaId,
      );
      emit(VentaLoaded(ventas: ventas));
    } catch (e) {
      emit(VentaError(message: e.toString()));
    }
  }

  Future<void> _onCreateVenta(
      CreateVenta event, Emitter<VentaState> emit) async {
    try {
      final venta = await crearVentaUseCase(event.venta, event.detalles);
      emit(VentaCreada(venta: venta));
      // Recargar lista después de crear, sin usar add() dentro del handler
      final ventas = await getVentasUseCase();
      emit(VentaLoaded(ventas: ventas));
    } catch (e, st) {
      log('VentaBloc._onCreateVenta error: $e', stackTrace: st, level: 1000);
      emit(VentaError(message: e.toString()));
    }
  }

  /// Obtiene el correlativo, construye la [Venta] completa y la persiste.
  /// La UI solo necesita despachar [ConfirmarVenta] con los items del carrito.
  Future<void> _onConfirmarVenta(
      ConfirmarVenta event, Emitter<VentaState> emit) async {
    try {
      // Si es consumo de owners (MetodoPago.owner),處理 differently
      if (event.metodoPago == MetodoPago.owner) {
        await _procesarOwnerSale(event, emit);
        return;
      }

      final numeroVenta = await getSiguienteNumeroVentaUseCase();
      final now = DateTime.now();
      final ventaId = const Uuid().v4();

      final tipoVenta =
          event.items.any((i) => i.ventaPorCaja) ? 'mayorista' : 'minorista';

      final detalles = event.items.asMap().entries.map((entry) {
        final i = entry.key;
        final d = entry.value;
        return VentaDetalle(
          id: '${ventaId}_${d.productoId}_$i',
          ventaId: ventaId,
          productoId: d.productoId,
          nombreProducto: d.nombreProducto,
          codigoProducto: d.codigoProducto,
          cantidad: d.cantidad,
          precioUnitario: d.precioUnitario,
          subtotal: d.subtotal,
          descuento: 0,
          ventaPorCaja: d.ventaPorCaja,
          ventaPorLibra: d.ventaPorLibra,
          unidadesPorCaja: d.unidadesPorCaja,
        );
      }).toList();

      log(
        'VentaBloc.ConfirmarVenta - numero=$numeroVenta, '
        'cliente="${event.cliente ?? "null"}", items=${detalles.length}, '
        'total=${event.total}, tipo=$tipoVenta, metodo=${event.metodoPago.name}',
      );

      final venta = Venta(
        id: ventaId,
        numeroVenta: numeroVenta,
        fecha: now,
        total: event.total,
        subtotal: event.total,
        descuento: 0,
        cliente: event.cliente?.isEmpty == true ? null : event.cliente,
        vendedor: null,
        estado: 'completada',
        fechaCreacion: now,
        detalles: detalles,
        tiendaId: event.tiendaId,
        origenStock: event.origenStock,
        origenTiendaId: event.origenTiendaId,
        tipoVenta: tipoVenta,
        metodoPago: event.metodoPago,
        pagado: event.paidCents > 0 ? event.paidCents / 100 : null,
        vuelto: event.changeCents > 0 ? event.changeCents / 100 : null,
      );

      final ventaCreada = await crearVentaUseCase(venta, detalles);
      emit(VentaCreada(venta: ventaCreada));
      final ventas = await getVentasUseCase();
      emit(VentaLoaded(ventas: ventas));

      _encolarSync(ventaCreada, detalles,
          paidCents: event.paidCents, changeCents: event.changeCents);
    } catch (e, st) {
      log('VentaBloc._onConfirmarVenta error: $e', stackTrace: st, level: 1000);
      emit(VentaError(message: e.toString()));
    }
  }

  /// Procesa un consumo de dueño (owner sale) - no se guarda como venta normal,
  /// pero sí descuenta stock localmente y llama al endpoint del servidor.
  Future<void> _procesarOwnerSale(
      ConfirmarVenta event, Emitter<VentaState> emit) async {
    final owner = (event.owner ?? 'OSMAR').toUpperCase().trim();
    final queue = sl<SyncQueueDatasource>();
    final productosDs = sl<ProductoLocalDataSource>();

    // Resolver IDs locales → cuid del servidor para que el backend descuente stock.
    final lines = <Map<String, dynamic>>[];
    bool faltanMapeos = false;
    final costosPorProducto = <String, double>{};
    for (final d in event.items) {
      final localId = d.productoId;
      final serverId = await queue.obtenerServerId(localId);
      if (serverId == null || serverId.trim().isEmpty) {
        faltanMapeos = true;
        log('VentaBloc: owner sale sin mapeo server_id para localProductId=$localId');
        continue;
      }
      final qty = d.cantidad;
      if (qty <= 0) continue;
      lines.add({'productId': serverId, 'quantity': qty});
      if (event.ownerUseCostPrice) {
        final p = await productosDs.obtenerPorId(localId);
        costosPorProducto[localId] =
            (p?.precioCosto ?? d.precioUnitario.round()).toDouble();
      }
    }

    // Intentar registrar en servidor
    final ok = (!faltanMapeos && lines.isNotEmpty)
        ? await _api.crearOwnerSale(owner: owner, lines: lines)
        : false;

    if (!ok) {
      // Si falla el servidor, aún así registramos localmente como venta de owner
      log('VentaBloc: owner sale no se registró en servidor, guardando local solo');
    }

    // Guardar localmente como venta normal (con metodoPago.owner) para mantener historial
    final numeroVenta = await getSiguienteNumeroVentaUseCase();
    final now = DateTime.now();
    final ventaId = const Uuid().v4();

    final tipoVenta =
        event.items.any((i) => i.ventaPorCaja) ? 'mayorista' : 'minorista';

    final detalles = event.items.asMap().entries.map((entry) {
      final i = entry.key;
      final d = entry.value;
      final unitPrice = event.ownerUseCostPrice
          ? (costosPorProducto[d.productoId] ?? d.precioUnitario)
          : 0.0;
      final subtotal = unitPrice * d.cantidad;
      return VentaDetalle(
        id: '${ventaId}_${d.productoId}_$i',
        ventaId: ventaId,
        productoId: d.productoId,
        nombreProducto: d.nombreProducto,
        codigoProducto: d.codigoProducto,
        cantidad: d.cantidad,
        precioUnitario: unitPrice,
        subtotal: subtotal,
        descuento: 0,
        ventaPorCaja: d.ventaPorCaja,
        ventaPorLibra: d.ventaPorLibra,
        unidadesPorCaja: d.unidadesPorCaja,
      );
    }).toList();

    final totalCosto = detalles.fold<double>(0, (s, d) => s + d.subtotal);
    final venta = Venta(
      id: ventaId,
      numeroVenta: numeroVenta,
      fecha: now,
      total: totalCosto,
      subtotal: totalCosto,
      descuento: 0,
      cliente: 'Consumo $owner',
      vendedor: null,
      estado: event.ownerPendingPayment ? 'pendiente' : 'completada',
      fechaCreacion: now,
      detalles: detalles,
      tiendaId: event.tiendaId,
      origenStock: event.origenStock,
      origenTiendaId: event.origenTiendaId,
      tipoVenta: tipoVenta,
      metodoPago: MetodoPago.owner,
      pagado: event.ownerPendingPayment ? 0 : totalCosto,
      vuelto: 0,
      notas: [
        if (event.ownerUseCostPrice) 'precio_costo=1',
        if (event.ownerPendingPayment) 'pago_pendiente=1',
      ].join(';'),
    );

    final ventaCreada = await crearVentaUseCase(venta, detalles);
    emit(VentaCreada(venta: ventaCreada));
    final ventas = await getVentasUseCase();
    emit(VentaLoaded(ventas: ventas));

log('VentaBloc: Owner sale procesada para $owner, items=${detalles.length}');
  }

  Future<void> _onDeleteVenta(
      DeleteVenta event, Emitter<VentaState> emit) async {
    try {
      await eliminarVentaUseCase(event.id);
      emit(VentaEliminada());
      final ventas = await getVentasUseCase();
      emit(VentaLoaded(ventas: ventas));
    } catch (e) {
      emit(VentaError(message: e.toString()));
    }
  }

  Future<void> _onUpdateVentaCompleta(
      UpdateVentaCompleta event, Emitter<VentaState> emit) async {
    try {
      final ventaActualizada =
          await actualizarVentaUseCase(event.venta, event.detalles);
      emit(VentaCreada(venta: ventaActualizada));
      final ventas = await getVentasUseCase();
      emit(VentaLoaded(ventas: ventas));
    } catch (e, st) {
      log('VentaBloc._onUpdateVentaCompleta error: $e',
          stackTrace: st, level: 1000);
      emit(VentaError(message: e.toString()));
    }
  }

  /// Encola la venta para sincronización remota en segundo plano.
  void _encolarSync(
    Venta venta,
    List<VentaDetalle> detalles, {
    required int paidCents,
    required int changeCents,
  }) {
    try {
      final queue = sl<SyncQueueDatasource>();
      final syncBloc = sl<SyncBloc>();
      queue
          .encolarVenta(venta, detalles,
              paidCents: paidCents, changeCents: changeCents)
          .then((_) {
        syncBloc.add(const DispatchPendingSync());
      }).catchError((e) {
        log('VentaBloc._encolarSync error: $e');
      });
    } catch (e) {
      log('VentaBloc._encolarSync (sl): $e');
    }
  }
}
