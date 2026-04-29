import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/config/index.dart';
import '../../../domain/entities/index.dart';

class ProductoPosCard extends StatelessWidget {
  final Producto producto;
  final bool enCarrito;
  final VoidCallback onAdd;

  const ProductoPosCard({
    super.key,
    required this.producto,
    required this.onAdd,
    this.enCarrito = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = producto;
    final price = NumberFormat('#,##0', 'es').format(p.precioVenta);
    final stock = p.stockActual ?? 0;

    final badgeColor = stock <= 0
        ? AppColors.error
        : p.tieneStockBajo
            ? AppColors.warningDark
            : const Color(0xFF2E7D32);

    return Card(
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: onAdd,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Imagen / placeholder ──────────────────────────────────────
            Expanded(
              flex: 4,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _buildImageArea(p),
                  // Stock badge — esquina superior izquierda
                  Positioned(
                    top: 6,
                    left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: badgeColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$stock left',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  // Botón agregar — esquina superior derecha
                  Positioned(
                    top: 4,
                    right: 4,
                    child: Material(
                      color: enCarrito ? AppColors.success : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      elevation: 2,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: onAdd,
                        child: Padding(
                          padding: const EdgeInsets.all(5),
                          child: Icon(
                            enCarrito ? Icons.check_circle : Icons.add,
                            size: 18,
                            color: enCarrito ? Colors.white : AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Etiqueta IN CART — cuando está en el carrito
                  if (enCarrito)
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        color: AppColors.success.withValues(alpha: 0.88),
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        alignment: Alignment.center,
                        child: const Text(
                          'IN CART',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // ── Info del producto ────────────────────────────────────────
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                      Text(
                        p.nombre,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                          color: AppColors.textPrimary,
                          height: 1.2,
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '\$$price',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageArea(Producto p) {
    if (p.imagenPath != null && p.imagenPath!.isNotEmpty) {
      final file = File(p.imagenPath!);
      return Image.file(
        file,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      color: const Color(0xFFF3F4F6),
      child: const Center(
        child: Icon(
          Icons.image_outlined,
          size: 40,
          color: Color(0xFFBDBDBD),
        ),
      ),
    );
  }
}
