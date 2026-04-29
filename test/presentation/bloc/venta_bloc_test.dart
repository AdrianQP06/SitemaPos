import 'package:almacen_ventas/domain/entities/index.dart';
import 'package:almacen_ventas/domain/repositories/index.dart';
import 'package:almacen_ventas/domain/usecases/venta/index.dart';
import 'package:almacen_ventas/presentation/bloc/venta/index.dart';
import 'package:almacen_ventas/core/services/api_service.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('VentaBloc', () {
    late _FakeVentaRepository repository;
    late VentaBloc bloc;

    setUp(() {
      repository = _FakeVentaRepository();
      bloc = VentaBloc(
        getVentasUseCase: GetVentasUseCase(repository),
        getVentasPorFechaUseCase: GetVentasPorFechaUseCase(repository),
        crearVentaUseCase: CrearVentaUseCase(repository),
        actualizarVentaUseCase: ActualizarVentaUseCase(repository),
        getSiguienteNumeroVentaUseCase:
            GetSiguienteNumeroVentaUseCase(repository),
        eliminarVentaUseCase: EliminarVentaUseCase(repository),
        api: _FakeApiService(),
      );
    });

    tearDown(() async {
      await bloc.close();
    });

    blocTest<VentaBloc, VentaState>(
      'carga ventas con LoadVentas',
      build: () => bloc,
      act: (bloc) => bloc.add(const LoadVentas()),
      expect: () => [
        isA<VentaLoading>(),
        isA<VentaLoaded>().having(
          (s) => s.ventas.length,
          'cantidad',
          1,
        ),
      ],
    );

    blocTest<VentaBloc, VentaState>(
      'filtra ventas por origen',
      build: () => bloc,
      act: (bloc) => bloc.add(
        const LoadVentas(
          origenStock: OrigenStock.tienda,
          origenTiendaId: 't1',
        ),
      ),
      expect: () => [
        isA<VentaLoading>(),
        isA<VentaLoaded>().having(
          (s) => s.ventas.length,
          'cantidad',
          1,
        ),
      ],
    );

    blocTest<VentaBloc, VentaState>(
      'crea venta y refresca listado',
      build: () => bloc,
      act: (bloc) => bloc.add(
        CreateVenta(
          venta: _venta(id: 'v2'),
          detalles: const [
            VentaDetalle(
              id: 'd2',
              ventaId: 'v2',
              productoId: 'p1',
              cantidad: 1,
              precioUnitario: 10,
              subtotal: 10,
            )
          ],
        ),
      ),
      wait: const Duration(milliseconds: 10),
      expect: () => [
        isA<VentaCreada>(),
        isA<VentaLoaded>().having(
          (s) => s.ventas.length,
          'cantidad',
          2,
        ),
      ],
    );
  });
}

class _FakeApiService extends ApiService {}

class _FakeVentaRepository implements VentaRepository {
  final List<Venta> _ventas = [_venta(id: 'v1')];

  @override
  Future<Venta> crearVenta(Venta venta, List<VentaDetalle> detalles) async => venta;

  @override
  Future<Venta> crearVentaTransaccional(Venta venta, List<VentaDetalle> detalles) async {
    _ventas.add(venta);
    return venta;
  }

  @override
  Future<Venta> actualizarVenta(Venta venta, List<VentaDetalle> detalles) async {
    final idx = _ventas.indexWhere((v) => v.id == venta.id);
    if (idx >= 0) {
      _ventas[idx] = venta;
    }
    return venta;
  }

  @override
  Future<void> eliminar(String id) async {
    _ventas.removeWhere((v) => v.id == id);
  }

  @override
  Future<Venta?> obtenerPorId(String id) async {
    for (final venta in _ventas) {
      if (venta.id == id) return venta;
    }
    return null;
  }

  @override
  Future<List<Venta>> obtenerPorRangoFechas(
    DateTime inicio,
    DateTime fin, {
    OrigenStock? origenStock,
    String? origenTiendaId,
  }) async {
    return _ventas
        .where((v) => !v.fecha.isBefore(inicio) && !v.fecha.isAfter(fin))
        .where((v) => origenStock == null || v.origenStock == origenStock)
        .where((v) => origenTiendaId == null || v.origenTiendaId == origenTiendaId)
        .toList();
  }

  @override
  Future<String> obtenerSiguienteNumeroVenta() async {
    return 'VTA-${(_ventas.length + 1).toString().padLeft(6, '0')}';
  }

  @override
  Future<List<Venta>> obtenerTodas({
    OrigenStock? origenStock,
    String? origenTiendaId,
  }) async =>
      _ventas
          .where((v) => origenStock == null || v.origenStock == origenStock)
          .where((v) => origenTiendaId == null || v.origenTiendaId == origenTiendaId)
          .toList();
}

Venta _venta({required String id}) {
  return Venta(
    id: id,
    numeroVenta: 'VTA-000001',
    fecha: DateTime(2026, 1, 1),
    total: 10,
    subtotal: 10,
    fechaCreacion: DateTime(2026, 1, 1),
    origenStock: id == 'v1' ? OrigenStock.tienda : OrigenStock.almacen,
    origenTiendaId: id == 'v1' ? 't1' : null,
  );
}
