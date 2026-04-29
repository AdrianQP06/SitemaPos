import 'package:almacen_ventas/domain/entities/index.dart';
import 'package:almacen_ventas/domain/repositories/index.dart';
import 'package:almacen_ventas/domain/usecases/producto/index.dart';
import 'package:almacen_ventas/domain/usecases/tienda/index.dart';
import 'package:almacen_ventas/presentation/bloc/producto/index.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ProductoBloc', () {
    late _FakeProductoRepository productoRepository;
    late _FakeTiendaRepository tiendaRepository;
    late ProductoBloc bloc;

    setUp(() {
      productoRepository = _FakeProductoRepository();
      tiendaRepository = _FakeTiendaRepository();
      bloc = ProductoBloc(
        getProductosUseCase: GetProductosUseCase(productoRepository),
        getProductosPorUbicacionUseCase:
            GetProductosPorUbicacionUseCase(productoRepository),
        searchProductosUseCase: SearchProductosUseCase(productoRepository),
        searchProductosPorUbicacionUseCase:
            SearchProductosPorUbicacionUseCase(productoRepository),
        crearProductoUseCase: CrearProductoUseCase(productoRepository),
        actualizarProductoUseCase: ActualizarProductoUseCase(productoRepository),
        eliminarProductoUseCase: EliminarProductoUseCase(productoRepository),
        eliminarProductoDeTiendaUseCase:
            EliminarProductoDeTiendaUseCase(tiendaRepository),
      );
    });

    tearDown(() async {
      await bloc.close();
    });

    blocTest<ProductoBloc, ProductoState>(
      'emite loading y loaded al cargar productos',
      build: () => bloc,
      act: (bloc) => bloc.add(const LoadProductos()),
      expect: () => [
        isA<ProductoLoading>(),
        isA<ProductoLoaded>().having(
          (s) => s.productos.length,
          'cantidad productos',
          2,
        ),
      ],
    );

    blocTest<ProductoBloc, ProductoState>(
      'crea producto y recarga listado',
      build: () => bloc,
      act: (bloc) async {
        bloc.add(AddProducto(_producto(id: '3', nombre: 'Yerba', codigo: 'Y01')));
        await Future<void>.delayed(const Duration(milliseconds: 1));
      },
      expect: () => [
        isA<ProductoLoading>(),
        isA<ProductoLoaded>().having(
          (s) => s.productos.length,
          'cantidad productos',
          3,
        ),
      ],
    );

    blocTest<ProductoBloc, ProductoState>(
      'actualiza producto y recarga listado',
      build: () => bloc,
      act: (bloc) async {
        bloc.add(UpdateProducto(_producto(id: '1', nombre: 'Arroz premium', codigo: 'A01')));
        await Future<void>.delayed(const Duration(milliseconds: 1));
      },
      expect: () => [
        isA<ProductoLoading>(),
        isA<ProductoLoaded>().having(
          (s) => s
              .productos
              .firstWhere((p) => p.id == '1')
              .nombre,
          'nombre actualizado',
          'Arroz premium',
        ),
      ],
    );

    blocTest<ProductoBloc, ProductoState>(
      'elimina producto y recarga listado',
      build: () => bloc,
      act: (bloc) async {
        bloc.add(const DeleteProducto('1'));
        await Future<void>.delayed(const Duration(milliseconds: 1));
      },
      expect: () => [
        isA<ProductoLoading>(),
        isA<ProductoLoaded>().having(
          (s) => s.productos.length,
          'cantidad productos',
          1,
        ),
      ],
    );
  });
}

class _FakeProductoRepository implements ProductoRepository {
  final List<Producto> _productos = [
    _producto(id: '1', nombre: 'Arroz', codigo: 'A01'),
    _producto(id: '2', nombre: 'Azucar', codigo: 'A02'),
  ];

  @override
  Future<Producto> actualizar(Producto producto) async {
    final idx = _productos.indexWhere((p) => p.id == producto.id);
    if (idx >= 0) {
      _productos[idx] = producto;
    }
    return producto;
  }

  @override
  Future<void> actualizarStock(String productoId, int cantidad) async {}

  @override
  Future<List<Producto>> buscarPorCodigo(String codigo) async =>
      _productos.where((p) => p.codigo == codigo).toList();

  @override
  Future<List<Producto>> buscarPorNombre(String query) async {
    final q = query.toLowerCase();
    return _productos
        .where((p) => p.nombre.toLowerCase().contains(q) || p.codigo.toLowerCase().contains(q))
        .toList();
  }

  @override
  Future<List<Producto>> buscarPorUbicacion(String query, {String? tiendaId}) async {
    return buscarPorNombre(query);
  }

  @override
  Future<Producto> crear(Producto producto) async {
    _productos.add(producto);
    return producto;
  }

  @override
  Future<void> eliminar(String id) async {
    _productos.removeWhere((p) => p.id == id);
  }

  @override
  Future<List<Producto>> obtenerConStockBajo() async => [];

  @override
  Future<Producto?> obtenerPorId(String id) async {
    for (final p in _productos) {
      if (p.id == id) return p;
    }
    return null;
  }

  @override
  Future<List<Producto>> obtenerTodos() async => List<Producto>.from(_productos);

  @override
  Future<List<Producto>> obtenerTodosPorUbicacion({String? tiendaId}) async {
    return obtenerTodos();
  }
}

class _FakeTiendaRepository implements TiendaRepository {
  @override
  Future<void> agregarStockEnTienda(String productoId, String tiendaId, int cantidad) async {}

  @override
  Future<Tienda> actualizar(Tienda tienda) async => tienda;

  @override
  Future<Tienda> crear(Tienda tienda) async => tienda;

  @override
  Future<void> eliminar(String id) async {}

  @override
  Future<void> eliminarProductoDeTienda(String productoId, String tiendaId) async {}

  @override
  Future<Tienda?> obtenerPorId(String id) async => null;

  @override
  Future<List<Tienda>> obtenerTodas() async => [];
}

Producto _producto({
  required String id,
  required String nombre,
  required String codigo,
}) {
  return Producto(
    id: id,
    codigo: codigo,
    nombre: nombre,
    precioVenta: 10,
    stockActual: 10,
    stockMinimo: 2,
  );
}
