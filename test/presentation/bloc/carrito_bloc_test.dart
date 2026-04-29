import 'package:almacen_ventas/domain/entities/index.dart';
import 'package:almacen_ventas/presentation/bloc/carrito/index.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CarritoBloc', () {
    blocTest<CarritoBloc, CarritoState>(
      'agrega producto al carrito con precio unitario',
      build: () => CarritoBloc(),
      act: (bloc) {
        bloc.add(AgregarAlCarrito(producto: _producto('p1'), cantidad: 13));
      },
      verify: (bloc) {
        final state = bloc.state;
        expect(state, isA<CarritoLoaded>());
        final loaded = state as CarritoLoaded;
        expect(loaded.totalCantidad, 13);
        expect(loaded.items.first.precioUnitario, 10);
      },
    );
  });
}

Producto _producto(String id) {
  return Producto(
    id: id,
    codigo: 'C$id',
    nombre: 'Producto $id',
    precioVenta: 10,
    stockActual: 100,
    stockMinimo: 1,
  );
}
