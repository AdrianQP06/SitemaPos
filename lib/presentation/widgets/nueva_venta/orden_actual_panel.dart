import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/config/index.dart';
import '../../../core/utils/display_text.dart';
import '../../bloc/carrito/index.dart';

class OrdenActualPanel extends StatelessWidget {
  final TextEditingController clienteController;
  final VoidCallback onCheckout;

  const OrdenActualPanel({
    super.key,
    required this.clienteController,
    required this.onCheckout,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(context),
          _buildCustomerRow(context),
          const Divider(height: 1, thickness: 1, indent: 16, endIndent: 16),
          Expanded(child: _buildItemsList(context)),
          const Divider(height: 1, thickness: 1, indent: 16, endIndent: 16),
          _buildTotales(context),
          _buildCheckoutButton(context),
        ],
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        color: Color(0xFF1F2937),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(18),
          topRight: Radius.circular(18),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.receipt_long_outlined, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Orden actual',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ),
          IconButton(
            onPressed: () => context.read<CarritoBloc>().add(LimpiarCarrito()),
            icon: const Icon(Icons.delete_sweep_outlined, color: Colors.white70, size: 20),
            tooltip: 'Vaciar carrito',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  // ── Customer ──────────────────────────────────────────────────────────────

  Widget _buildCustomerRow(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.person_outline, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: clienteController,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              decoration: const InputDecoration(
                hintText: 'Cliente (opcional)',
                hintStyle: TextStyle(color: Colors.grey, fontWeight: FontWeight.w400),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          const Icon(Icons.edit_outlined, size: 14, color: Colors.grey),
        ],
      ),
    );
  }

  // ── Lista de items ────────────────────────────────────────────────────────

  Widget _buildItemsList(BuildContext context) {
    return BlocBuilder<CarritoBloc, CarritoState>(
      builder: (context, state) {
        if (state is CarritoEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.shopping_cart_outlined, size: 48, color: Color(0xFFBDBDBD)),
                SizedBox(height: 8),
                Text(
                  'Carrito vacío',
                  style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          );
        }
        if (state is! CarritoLoaded) return const SizedBox.shrink();

        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 6),
          itemCount: state.items.length,
          itemBuilder: (context, i) {
            final item = state.items[i];
            final precio = NumberFormat('#,##0', 'es').format(item.precioUnitario);
            final subtotal = NumberFormat('#,##0', 'es').format(item.subtotal);
            final imagenPath = state.imagenPath(item.productoId);

            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  // Thumbnail
                  ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: SizedBox(
                      width: 40,
                      height: 40,
                      child: _buildThumb(imagenPath),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          cartLineProductLabel(
                            nombreProducto: item.nombreProducto,
                            codigoProducto: item.codigoProducto,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.ventaPorCaja && item.unidadesPorCaja != null
                              ? '${item.cantidadDisplay} cajas × \$$precio'
                              : '${item.cantidad} und × \$$precio',
                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  // Subtotal + quitar
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '\$$subtotal',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      GestureDetector(
                        onTap: () => context.read<CarritoBloc>().add(
                              QuitarDelCarrito(item.productoId),
                            ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            '✕',
                            style: TextStyle(
                              color: AppColors.error,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildThumb(String? imagenPath) {
    if (imagenPath != null && imagenPath.isNotEmpty) {
      return Image.file(
        File(imagenPath),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _thumbPlaceholder(),
      );
    }
    return _thumbPlaceholder();
  }

  Widget _thumbPlaceholder() {
    return Container(
      color: const Color(0xFFE5E7EB),
      child: const Center(
        child: Icon(Icons.inventory_2_outlined, size: 22, color: Color(0xFF9CA3AF)),
      ),
    );
  }

  // ── Totales ──────────────────────────────────────────────────────────────

  Widget _buildTotales(BuildContext context) {
    return BlocBuilder<CarritoBloc, CarritoState>(
      builder: (context, state) {
        final subtotal = state is CarritoLoaded ? state.subtotal : 0.0;
        final total = state is CarritoLoaded ? state.total : 0.0;
        String fmt(double v) => NumberFormat('#,##0', 'es').format(v);

        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
          child: Column(
            children: [
              _totalRow('Subtotal', '\$${fmt(subtotal)} CUP'),
              const SizedBox(height: 4),
              _totalRow('Descuento', '\$0 CUP', muted: true),
              const Divider(height: 16),
              Row(
                children: [
                  const Text(
                    'TOTAL A PAGAR',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                  ),
                  const Spacer(),
                    Text(
                    '\$${fmt(total)} CUP',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 17,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
            ],
          ),
        );
      },
    );
  }

  Widget _totalRow(String label, String value, {bool muted = false}) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: muted ? Colors.grey : AppColors.textSecondary,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: muted ? Colors.grey : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  // ── Botón checkout ────────────────────────────────────────────────────────

  Widget _buildCheckoutButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: SizedBox(
        height: 46,
        child: FilledButton.icon(
          onPressed: onCheckout,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          icon: const Icon(Icons.payment_outlined, size: 18),
          label: const Text(
            'Proceder a pagar',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
        ),
      ),
    );
  }
}
