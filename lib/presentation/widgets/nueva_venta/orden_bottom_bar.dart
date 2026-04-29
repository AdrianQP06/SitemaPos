import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/config/index.dart';
import '../../bloc/carrito/index.dart';

class OrdenBottomBar extends StatelessWidget {
  final VoidCallback onOpenOrden;
  final VoidCallback onCheckout;

  const OrdenBottomBar({
    super.key,
    required this.onOpenOrden,
    required this.onCheckout,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: BlocBuilder<CarritoBloc, CarritoState>(
          builder: (context, state) {
            final loaded = state is CarritoLoaded ? state : null;
            final items = loaded?.items.length ?? 0;
            final total = loaded?.total ?? 0.0;

            return Row(
              children: [
                InkWell(
                  onTap: onOpenOrden,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    child: Row(
                      children: [
                        const Icon(Icons.shopping_bag_outlined, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          '$items',
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'Productos',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '${NumberFormat('#,##0.##', 'es').format(total)} CUP',
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 42,
                  child: FilledButton(
                    onPressed: items == 0 ? null : onCheckout,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.textOnPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Pagar',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
