import 'package:almacen_ventas/domain/entities/index.dart';
import 'package:almacen_ventas/domain/repositories/index.dart';
import 'package:almacen_ventas/domain/usecases/venta/crear_venta_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CrearVentaUseCase', () {
    test('usa el repositorio transaccional cuando crea venta', () async {
      final repository = _FakeVentaRepository();
      final useCase = CrearVentaUseCase(repository);
      final venta = _ventaBase();
      final detalles = [_detalleBase()];

      final result = await useCase(venta, detalles);

      expect(result.id, venta.id);
      expect(repository.transaccionalLlamado, isTrue);
      expect(repository.ventaRecibida, venta);
      expect(repository.detallesRecibidos, detalles);
    });

    test('preserva origen de stock en la venta', () async {
      final repository = _FakeVentaRepository();
      final useCase = CrearVentaUseCase(repository);
      final venta = Venta(
        id: 'v2',
        numeroVenta: 'VTA-000002',
        fecha: DateTime(2026, 1, 2),
        total: 50,
        subtotal: 50,
        origenStock: OrigenStock.tienda,
        origenTiendaId: 't1',
      );

      await useCase(venta, [_detalleBase()]);

      expect(repository.ventaRecibida?.origenStock, OrigenStock.tienda);
      expect(repository.ventaRecibida?.origenTiendaId, 't1');
    });

    test('propaga error si falla la transacción', () async {
      final repository = _FakeVentaRepository(shouldThrow: true);
      final useCase = CrearVentaUseCase(repository);

      expect(
        () => useCase(_ventaBase(), [_detalleBase()]),
        throwsA(isA<StateError>()),
      );
      expect(repository.transaccionalLlamado, isTrue);
    });
  });
}

class _FakeVentaRepository implements VentaRepository {
  final bool shouldThrow;
  bool transaccionalLlamado = false;
  Venta? ventaRecibida;
  List<VentaDetalle>? detallesRecibidos;

  _FakeVentaRepository({this.shouldThrow = false});

  @override
  Future<Venta> crearVenta(Venta venta, List<VentaDetalle> detalles) async => venta;

  @override
  Future<Venta> crearVentaTransaccional(Venta venta, List<VentaDetalle> detalles) async {
    transaccionalLlamado = true;
    ventaRecibida = venta;
    detallesRecibidos = detalles;
    if (shouldThrow) {
      throw StateError('rollback');
    }
    return venta;
  }

  @override
  Future<Venta> actualizarVenta(Venta venta, List<VentaDetalle> detalles) async =>
      venta;

  @override
  Future<void> eliminar(String id) async {}

  @override
  Future<Venta?> obtenerPorId(String id) async => null;

  @override
  Future<List<Venta>> obtenerPorRangoFechas(
    DateTime inicio,
    DateTime fin, {
    OrigenStock? origenStock,
    String? origenTiendaId,
  }) async =>
      [];

  @override
  Future<String> obtenerSiguienteNumeroVenta() async => 'VTA-000001';

  @override
  Future<List<Venta>> obtenerTodas({
    OrigenStock? origenStock,
    String? origenTiendaId,
  }) async =>
      [];
}

Venta _ventaBase() {
  return Venta(
    id: 'v1',
    numeroVenta: 'VTA-000001',
    fecha: DateTime(2026, 1, 1),
    total: 100,
    subtotal: 100,
    fechaCreacion: DateTime(2026, 1, 1),
    tiendaId: null,
  );
}

VentaDetalle _detalleBase() {
  return const VentaDetalle(
    id: 'd1',
    ventaId: 'v1',
    productoId: 'p1',
    cantidad: 2,
    precioUnitario: 50,
    subtotal: 100,
  );
}
