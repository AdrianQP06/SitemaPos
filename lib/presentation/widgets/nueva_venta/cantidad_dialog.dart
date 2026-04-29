import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/config/app_sizes.dart';
import '../../../domain/entities/index.dart';

class ResultadoCantidad {
  final int cantidad;
  final bool ventaPorCaja;
  final bool ventaPorLibra;
  ResultadoCantidad({
    required this.cantidad,
    this.ventaPorCaja = false,
    this.ventaPorLibra = false,
  });
}

class CantidadDialog extends StatefulWidget {
  final String nombreProducto;
  final int cantidadInicial;
  final int? stockMaximo;
  final Producto? producto;
  final VentaDetalle? itemExistente;

  const CantidadDialog({
    super.key,
    required this.nombreProducto,
    required this.cantidadInicial,
    this.stockMaximo,
    this.producto,
    this.itemExistente,
  });

  @override
  State<CantidadDialog> createState() => _CantidadDialogState();
}

class _CantidadDialogState extends State<CantidadDialog> {
  late final TextEditingController _cantidadController;
  late TipoUnidad _tipoVenta;

  TipoUnidad get _tipoUnidadProducto =>
      widget.producto?.tipoUnidad ?? TipoUnidad.unidad;

  int? _getMaxEnTipoActual() {
    final max = widget.stockMaximo;
    if (max == null) return null;
    if (_tipoVenta == TipoUnidad.caja) {
      final upc = widget.producto?.unidadesPorCaja;
      return upc != null && upc > 0 ? max ~/ upc : max;
    }
    return max;
  }

  @override
  void initState() {
    super.initState();
    final itemExistente = widget.itemExistente;
    if (itemExistente != null) {
      _tipoVenta = itemExistente.ventaPorCaja
          ? TipoUnidad.caja
          : itemExistente.ventaPorLibra
              ? TipoUnidad.libra
              : TipoUnidad.unidad;
    } else {
      _tipoVenta = _tipoUnidadProducto;
    }
    _cantidadController = TextEditingController(
      text: widget.cantidadInicial.toString(),
    );
  }

  @override
  void dispose() {
    _cantidadController.dispose();
    super.dispose();
  }

  void _cambiarCantidad(int delta) {
    final actual = int.tryParse(_cantidadController.text) ?? 0;
    final max = _getMaxEnTipoActual() ?? 0;
    final siguiente = (actual + delta).clamp(0, max);
    _cantidadController.text = siguiente.toString();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final viewInsets = media.viewInsets;
    final maxStock = _getMaxEnTipoActual();
    final maxDialogHeight = media.size.height - viewInsets.bottom - 48;

    return AlertDialog(
      title: const Text('Cantidad a ingresar'),
      insetPadding: EdgeInsets.symmetric(
        horizontal: AppSizes.responsivePadding(context),
        vertical: AppSizes.gapSmall(context),
      ),
      contentPadding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: 16,
      ),
      content: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxDialogHeight),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            Text(
              widget.nombreProducto,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 12),
            SegmentedButton<TipoUnidad>(
              segments: [
                const ButtonSegment(
                  value: TipoUnidad.unidad,
                  label: Text('Unidad'),
                  icon: Icon(Icons.numbers),
                ),
                if (_tipoUnidadProducto == TipoUnidad.caja)
                  const ButtonSegment(
                    value: TipoUnidad.caja,
                    label: Text('Caja'),
                    icon: Icon(Icons.inventory_2_outlined),
                  ),
                if (_tipoUnidadProducto == TipoUnidad.libra)
                  const ButtonSegment(
                    value: TipoUnidad.libra,
                    label: Text('Libra'),
                    icon: Icon(Icons.scale),
                  ),
              ],
              selected: {_tipoVenta},
              onSelectionChanged: (s) {
                setState(() {
                  _tipoVenta = s.first;
                  final max = _getMaxEnTipoActual() ?? 0;
                  final actual = int.tryParse(_cantidadController.text) ?? 0;
                  _cantidadController.text = actual.clamp(0, max).toString();
                });
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                IconButton(
                  onPressed: () => setState(() => _cambiarCantidad(-1)),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Expanded(
                  child: TextField(
                    controller: _cantidadController,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: _tipoVenta.label,
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _cambiarCantidad(1)),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              maxStock != null
                  ? '${_tipoVenta.label}s disponibles: $maxStock'
                  : 'Usa + / - para cambiar',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            final cantidad = int.tryParse(_cantidadController.text.trim()) ?? 0;
            final max = _getMaxEnTipoActual();
            if (cantidad < 0) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('La cantidad no puede ser negativa'),
                  backgroundColor: Colors.red,
                ),
              );
              return;
            }
            if (max != null && cantidad > max) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Máximo $max ${_tipoVenta.label}(s) en stock',
                  ),
                  backgroundColor: Colors.red,
                ),
              );
              return;
            }
            Navigator.of(context).pop(
              ResultadoCantidad(
                cantidad: cantidad,
                ventaPorCaja: _tipoVenta == TipoUnidad.caja,
                ventaPorLibra: _tipoVenta == TipoUnidad.libra,
              ),
            );
          },
          child: const Text('Aceptar'),
        ),
      ],
    );
  }
}