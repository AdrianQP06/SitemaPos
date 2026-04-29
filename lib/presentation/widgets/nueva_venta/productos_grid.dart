import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/index.dart';
import '../../bloc/carrito/index.dart';
import 'producto_pos_card.dart';

class ProductosGrid extends StatelessWidget {
  final List<Producto> productos;
  final Future<void> Function(Producto) onAdd;

  const ProductosGrid({
    super.key,
    required this.productos,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    if (productos.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.inventory_2_outlined, size: 56, color: Color(0xFFBDBDBD)),
            const SizedBox(height: 12),
            Text(
              'No hay productos disponibles',
              style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      );
    }

    return BlocBuilder<CarritoBloc, CarritoState>(
      builder: (context, carritoState) {
        final idsEnCarrito = <String>{};
        if (carritoState is CarritoLoaded) {
          for (final item in carritoState.items) {
            idsEnCarrito.add(item.productoId);
          }
        }

            return LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            // En el layout POS ancho el área de productos puede ser ~350-600px
            final crossAxisCount = w >= 700
                ? 4
                : w >= 460
                    ? 3
                    : 2;

            return GridView.builder(
              padding: const EdgeInsets.all(4),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 0.88,
              ),
              itemCount: productos.length,
              itemBuilder: (context, i) {
                final p = productos[i];
                return ProductoPosCard(
                  producto: p,
                  enCarrito: idsEnCarrito.contains(p.id),
                  onAdd: () => onAdd(p),
                );
              },
            );
          },
        );
      },
    );
  }
}
