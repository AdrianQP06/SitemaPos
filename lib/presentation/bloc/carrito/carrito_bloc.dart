import 'dart:developer' as developer;
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/index.dart';

part 'carrito_event.dart';
part 'carrito_state.dart';

class CarritoBloc extends Bloc<CarritoEvent, CarritoState> {
  final Map<String, Producto> _productosPorId = {};

  CarritoBloc() : super(CarritoEmpty()) {
    on<AgregarAlCarrito>(_onAgregarAlCarrito);
    on<QuitarDelCarrito>(_onQuitarDelCarrito);
    on<ActualizarCantidad>(_onActualizarCantidad);
    on<LimpiarCarrito>(_onLimpiarCarrito);
  }

  void _onAgregarAlCarrito(
      AgregarAlCarrito event, Emitter<CarritoState> emit) {
    developer.log('CarritoBloc: received - producto=${event.producto.nombre}, cantidad=${event.cantidad}, ventaPorCaja=${event.ventaPorCaja}, ventaPorLibra=${event.ventaPorLibra}', name: 'POS');
    
    final prevState = state is CarritoLoaded ? state as CarritoLoaded : null;
    final items = prevState != null
        ? List<VentaDetalle>.from(prevState.items)
        : <VentaDetalle>[];

    final p = event.producto;
    developer.log('CarritoBloc: producto - id=${p.id}, nombre=${p.nombre}, precioVenta=${p.precioVenta}, precioCaja=${p.precioCaja}, unidadesPorCaja=${p.unidadesPorCaja}', name: 'POS');
    
    final int cantidadUnidades;
    final double precioUnit;
    final bool ventaPorCaja;
    final bool ventaPorLibra;
    final int? unidadesPorCaja;

    if (event.ventaPorCaja && (p.unidadesPorCaja ?? 0) > 0) {
      ventaPorCaja = true;
      ventaPorLibra = false;
      unidadesPorCaja = p.unidadesPorCaja;
      cantidadUnidades = event.cantidad * p.unidadesPorCaja!;
      precioUnit = p.precioVenta.toDouble();
      developer.log('CarritoBloc: ventaPorCaja=true, cantidadUnidades=$cantidadUnidades, precioUnit=$precioUnit', name: 'POS');
    } else if (event.ventaPorLibra) {
      ventaPorCaja = false;
      ventaPorLibra = true;
      unidadesPorCaja = null;
      cantidadUnidades = event.cantidad;
      precioUnit = p.precioVenta.toDouble();
      developer.log('CarritoBloc: ventaPorLibra=true, cantidadUnidades=$cantidadUnidades, precioUnit=$precioUnit', name: 'POS');
    } else {
      ventaPorCaja = false;
      ventaPorLibra = false;
      unidadesPorCaja = null;
      cantidadUnidades = event.cantidad;
      precioUnit = p.precioVenta.toDouble();
      developer.log('CarritoBloc: venta por unidad, cantidadUnidades=$cantidadUnidades, precioUnit=$precioUnit', name: 'POS');
    }

    final existente = items.indexWhere((i) =>
        i.productoId == p.id &&
        i.ventaPorCaja == ventaPorCaja &&
        i.ventaPorLibra == ventaPorLibra);
    _productosPorId[p.id] = p;
    if (existente >= 0) {
      final actual = items[existente];
      final nuevaCantidad = actual.cantidad + cantidadUnidades;
      final nuevoPrecio = ventaPorCaja ? precioUnit : actual.precioUnitario;
      items[existente] = VentaDetalle(
        id: actual.id,
        ventaId: actual.ventaId,
        productoId: actual.productoId,
        nombreProducto: actual.nombreProducto,
        codigoProducto: actual.codigoProducto,
        cantidad: nuevaCantidad,
        precioUnitario: nuevoPrecio,
        subtotal: nuevaCantidad * nuevoPrecio,
        descuento: actual.descuento,
        ventaPorCaja: ventaPorCaja,
        ventaPorLibra: ventaPorLibra,
        unidadesPorCaja: unidadesPorCaja ?? actual.unidadesPorCaja,
      );
    } else {
      final subtotal = cantidadUnidades * precioUnit;
      items.add(VentaDetalle(
        id: 'temp_${p.id}_${DateTime.now().millisecondsSinceEpoch}',
        ventaId: '',
        productoId: p.id,
        nombreProducto: p.nombre,
        codigoProducto: p.codigo,
        cantidad: cantidadUnidades,
        precioUnitario: precioUnit,
        subtotal: subtotal,
        ventaPorCaja: ventaPorCaja,
        ventaPorLibra: ventaPorLibra,
        unidadesPorCaja: unidadesPorCaja,
      ));
    }

    emit(CarritoLoaded(items: items, productos: Map.unmodifiable(_productosPorId)));
  }

  void _onQuitarDelCarrito(
      QuitarDelCarrito event, Emitter<CarritoState> emit) {
    if (state is! CarritoLoaded) return;
    final s = state as CarritoLoaded;
    _productosPorId.remove(event.productoId);
    final items =
        s.items.where((i) => i.productoId != event.productoId).toList();
    if (items.isEmpty) {
      emit(CarritoEmpty());
    } else {
      emit(CarritoLoaded(items: items, productos: Map.unmodifiable(_productosPorId)));
    }
  }

  void _onActualizarCantidad(
      ActualizarCantidad event, Emitter<CarritoState> emit) {
    if (state is! CarritoLoaded) return;
    final s = state as CarritoLoaded;
    final items = s.items;
    final idx = items.indexWhere((i) => i.productoId == event.productoId);
    if (idx < 0) return;

    final actual = items[idx];
    final int cantidadUnidades;
    final double precioUnit;

    if (event.ventaPorCaja &&
        actual.unidadesPorCaja != null &&
        actual.unidadesPorCaja! > 0) {
      cantidadUnidades = event.cantidad * actual.unidadesPorCaja!;
      final p = _productosPorId[event.productoId];
      precioUnit = p != null
          ? p.precioCajaEfectivo.toDouble()
          : actual.precioUnitario;
    } else {
      cantidadUnidades = event.cantidad;
      final p = _productosPorId[event.productoId];
      precioUnit = p != null ? p.precioVenta.toDouble() : actual.precioUnitario;
    }

    if (cantidadUnidades <= 0) {
      final nuevos = items.where((i) => i.productoId != event.productoId).toList();
      emit(nuevos.isEmpty
          ? CarritoEmpty()
          : CarritoLoaded(items: nuevos, productos: Map.unmodifiable(_productosPorId)));
      return;
    }

    final nuevos = List<VentaDetalle>.from(items);
    nuevos[idx] = VentaDetalle(
      id: actual.id,
      ventaId: actual.ventaId,
      productoId: actual.productoId,
      nombreProducto: actual.nombreProducto,
      codigoProducto: actual.codigoProducto,
      cantidad: cantidadUnidades,
      precioUnitario: precioUnit,
      subtotal: cantidadUnidades * precioUnit,
      descuento: actual.descuento,
      ventaPorCaja: actual.ventaPorCaja,
      ventaPorLibra: actual.ventaPorLibra,
      unidadesPorCaja: actual.unidadesPorCaja,
    );
    emit(CarritoLoaded(items: nuevos, productos: Map.unmodifiable(_productosPorId)));
  }

  void _onLimpiarCarrito(LimpiarCarrito event, Emitter<CarritoState> emit) {
    _productosPorId.clear();
    emit(CarritoEmpty());
  }
}
