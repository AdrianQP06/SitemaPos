import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/config/index.dart';
import '../../../core/di/index.dart';
import '../../../core/services/seguridad_service.dart';
import '../../../domain/entities/index.dart';

class CheckoutDialog extends StatefulWidget {
  final double total;

  /// Devuelve el [MetodoPago], si se debe imprimir, y los montos de pago/vuelto
  /// en centavos (enteros, p. ej. 250 CUP → 25000).
  final void Function(
    MetodoPago metodoPago,
    bool imprimirTicket,
    int paidCents,
    int changeCents,
    String? owner,
    bool ownerUseCostPrice,
    bool ownerPendingPayment,
  ) onComplete;

  const CheckoutDialog({
    super.key,
    required this.total,
    required this.onComplete,
  });

  @override
  State<CheckoutDialog> createState() => _CheckoutDialogState();
}

class _CheckoutDialogState extends State<CheckoutDialog> {
  MetodoPago _metodo = MetodoPago.cup;
  bool _imprimirTicket = false;
  final _cashController = TextEditingController(text: '');
  String _owner = 'OSMAR';
  bool _ownerUseCostPrice = false;
  bool _ownerPendingPayment = false;
  final _ownerPasswordController = TextEditingController();

  double get _cash {
    final raw = _cashController.text.trim().replaceAll(',', '.');
    return double.tryParse(raw) ?? 0;
  }

  bool get _puedeCompletar => switch (_metodo) {
        MetodoPago.cup => _cash >= widget.total,
        MetodoPago.transferencia => true,
        MetodoPago.owner =>
          !_ownerUseCostPrice || _ownerPasswordController.text.trim().isNotEmpty,
      };

  @override
  void dispose() {
    _cashController.dispose();
    _ownerPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.##', 'es');
    final totalFmt = fmt.format(widget.total);
    final media = MediaQuery.of(context);
    final screenWidth = media.size.width;
    final dialogWidth = screenWidth < 500 ? screenWidth * 0.92 : 420.0;
    final viewInsets = media.viewInsets;
    final bottomPadding = 16.0;
    final maxDialogHeight = media.size.height - viewInsets.bottom - 48;

    return AlertDialog(
      scrollable: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      insetPadding: EdgeInsets.symmetric(
        horizontal: AppSizes.responsivePadding(context),
        vertical: AppSizes.gapSmall(context),
      ),
      title: Row(
        children: [
          const Icon(Icons.payments_outlined),
          const SizedBox(width: 8),
          const Expanded(child: Text('Completar pago')),
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
            tooltip: 'Cerrar',
          ),
        ],
      ),
      contentPadding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: bottomPadding,
      ),
      content: SizedBox(
        width: dialogWidth,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxDialogHeight),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              // ── Total ───────────────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                  border:
                      Border.all(color: AppColors.primary.withValues(alpha: 0.22)),
                ),
                child: Column(
                  children: [
                    const Text(
                      'TOTAL A PAGAR',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textSecondary,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$totalFmt CUP',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ── Selector de método de pago ───────────────────────────────
              const Text(
                'Método de pago',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              _MetodoPagoSelector(
                seleccionado: _metodo,
                onChanged: (m) => setState(() {
                  _metodo = m;
                  _cashController.clear();
                }),
              ),
              const SizedBox(height: 16),

              // ── Sección dinámica según método ────────────────────────────
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, anim) =>
                    FadeTransition(opacity: anim, child: child),
                child: _buildSeccionMetodo(fmt),
              ),
              const SizedBox(height: 16),

              // ── Interruptor de impresión ─────────────────────────────────
              Container(
                decoration: BoxDecoration(
                  color: _imprimirTicket
                      ? Colors.green.shade50
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _imprimirTicket
                        ? Colors.green.shade300
                        : Colors.grey.shade300,
                  ),
                ),
                child: SwitchListTile(
                  dense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                  secondary: Icon(
                    _imprimirTicket
                        ? Icons.print_outlined
                        : Icons.print_disabled_outlined,
                    color: _imprimirTicket
                        ? Colors.green.shade700
                        : Colors.grey.shade500,
                    size: 22,
                  ),
                  title: Text(
                    _imprimirTicket ? 'Imprimir ticket' : 'Sin impresión',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: _imprimirTicket
                          ? Colors.green.shade700
                          : Colors.grey.shade600,
                    ),
                  ),
                  subtitle: Text(
                    _imprimirTicket
                        ? 'Se enviará el recibo a la impresora'
                        : 'La venta se registra sin imprimir recibo',
                    style: const TextStyle(fontSize: 11),
                  ),
                  value: _imprimirTicket,
                  activeThumbColor: Colors.green.shade700,
                  onChanged: (v) => setState(() => _imprimirTicket = v),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _puedeCompletar
              ? () async {
                  if (_metodo == MetodoPago.owner && _ownerUseCostPrice) {
                    final ok = await sl<SeguridadService>()
                        .verificarCredencial(_ownerPasswordController.text);
                    if (!ok) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Código inválido para precio de costo'),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }
                  }
                  final int paidCents;
                  final int changeCents;
                  if (_metodo == MetodoPago.transferencia) {
                    paidCents  = (widget.total * 100).round();
                    changeCents = 0;
                  } else {
                    paidCents   = (_cash * 100).round();
                    final change = _cash - widget.total;
                    changeCents = change > 0 ? (change * 100).round() : 0;
                  }
                  widget.onComplete(
                    _metodo,
                    _imprimirTicket,
                    paidCents,
                    changeCents,
                    _metodo == MetodoPago.owner ? _owner : null,
                    _metodo == MetodoPago.owner && _ownerUseCostPrice,
                    _metodo == MetodoPago.owner && _ownerPendingPayment,
                  );
                }
              : null,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.textOnPrimary,
          ),
          child: const Text('Completar pago'),
        ),
      ],
    );
  }

Widget _buildSeccionMetodo(NumberFormat fmt) {
    return switch (_metodo) {
      MetodoPago.cup => _buildSeccionCup(fmt),
      MetodoPago.transferencia => _buildSeccionInfo(
          key: const ValueKey('trans'),
          icon: Icons.account_balance,
          color: const Color(0xFF0D47A1),
          titulo: 'Pago por transferencia',
          descripcion:
              'Confirma que el cliente haya realizado la transferencia bancaria.',
        ),
      MetodoPago.owner => _buildSeccionOwner(),
    };
  }

  Widget _buildSeccionOwner() {
    return Column(
      key: const ValueKey('owner'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSeccionInfo(
          key: const ValueKey('ownerInfo'),
          icon: Icons.person_outline,
          color: const Color(0xFF00897B),
          titulo: 'Consumo de dueños',
          descripcion:
              'Consumo de productos por los dueños (Osmar/Alex). Registra movimiento sin costo.',
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: _owner,
          decoration: InputDecoration(
            labelText: 'Dueño',
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
          items: const [
            DropdownMenuItem(value: 'OSMAR', child: Text('OSMAR')),
            DropdownMenuItem(value: 'ALEX', child: Text('ALEX')),
          ],
          onChanged: (v) => setState(() => _owner = v ?? 'OSMAR'),
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          dense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 2),
          title: const Text('Precio de costo'),
          subtitle: const Text('Requiere contraseña de autorización'),
          value: _ownerUseCostPrice,
          onChanged: (v) => setState(() {
            _ownerUseCostPrice = v;
            if (!v) _ownerPasswordController.clear();
          }),
        ),
        if (_ownerUseCostPrice)
          TextField(
            controller: _ownerPasswordController,
            obscureText: true,
            textInputAction: TextInputAction.done,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'PIN o contraseña',
              hintText: 'Ingrese la clave de autorización',
              prefixIcon: const Icon(Icons.lock_outline),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        const SizedBox(height: 8),
        SwitchListTile(
          dense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 2),
          title: const Text('Pago pendiente'),
          subtitle: const Text('Registra la compra pendiente de cobro'),
          value: _ownerPendingPayment,
          onChanged: (v) => setState(() => _ownerPendingPayment = v),
        ),
      ],
    );
  }

  Widget _buildSeccionCup(NumberFormat fmt) {
    final change = _cash - widget.total;
    final changeFmt = fmt.format(change < 0 ? 0 : change);

    return Column(
      key: const ValueKey('cup'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Efectivo recibido (CUP)',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _cashController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            hintText: '0',
            prefixIcon: const Icon(Icons.attach_money),
            filled: true,
            fillColor: Colors.white,
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _QuickAmountChip(
              label: 'Exacto',
              onTap: () => setState(
                  () => _cashController.text = widget.total.toStringAsFixed(0)),
            ),
            _QuickAmountChip(
              label: '100',
              onTap: () => setState(() => _cashController.text = '100'),
            ),
            _QuickAmountChip(
              label: '500',
              onTap: () => setState(() => _cashController.text = '500'),
            ),
            _QuickAmountChip(
              label: '1000',
              onTap: () => setState(() => _cashController.text = '1000'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Text('Vuelto', style: TextStyle(fontWeight: FontWeight.w700)),
            const Spacer(),
            Text(
              '$changeFmt CUP',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: change >= 0 ? AppColors.success : AppColors.error,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSeccionInfo({
    required Key key,
    required IconData icon,
    required Color color,
    required String titulo,
    required String descripcion,
  }) {
    return Container(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.20)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: TextStyle(
                      fontWeight: FontWeight.w700, color: color, fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  descripcion,
                  style: TextStyle(
                      color: Colors.grey.shade600, fontSize: 12, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Selector de método ────────────────────────────────────────────────────────

class _MetodoPagoSelector extends StatelessWidget {
  final MetodoPago seleccionado;
  final ValueChanged<MetodoPago> onChanged;

  const _MetodoPagoSelector({
    required this.seleccionado,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    const metodos = [MetodoPago.cup, MetodoPago.transferencia, MetodoPago.owner];
    return Row(
      children: metodos.map((m) {
        final isSelected = m == seleccionado;
        final (icon, color) = switch (m) {
          MetodoPago.cup => (Icons.payments_outlined, const Color(0xFF1565C0)),
          MetodoPago.transferencia =>
            (Icons.account_balance_outlined, const Color(0xFF6A1B9A)),
          MetodoPago.owner =>
            (Icons.person_outline, const Color(0xFF00897B)),
        };
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: GestureDetector(
              onTap: () => onChanged(m),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? color.withValues(alpha: 0.12)
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? color : Colors.grey.shade300,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon,
                        color: isSelected ? color : Colors.grey.shade500,
                        size: 22),
                    const SizedBox(height: 4),
                    Text(
                      m.label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: isSelected
                            ? FontWeight.w800
                            : FontWeight.w500,
                        color:
                            isSelected ? color : Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ── Quick amount chip ─────────────────────────────────────────────────────────

class _QuickAmountChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickAmountChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.backgroundSecondary,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}
