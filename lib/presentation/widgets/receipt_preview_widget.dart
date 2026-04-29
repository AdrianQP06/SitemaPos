import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/config/index.dart';

/// Vista previa del recibo térmico con dimensiones reales (58mm / 80mm).
/// Refleja en tiempo real todos los campos de [ReceiptConfig].
class ReceiptPreviewWidget extends StatelessWidget {
  final ReceiptConfig config;
  final String? nombreCliente;
  final List<ReceiptPreviewItem>? items;
  final double total;

  const ReceiptPreviewWidget({
    super.key,
    required this.config,
    this.nombreCliente,
    this.items,
    this.total = 0,
  });

  static const double _width58mm = 130.0;
  static const double _width80mm = 180.0;

  double get _receiptWidth =>
      config.paperSize == ReceiptPaperSize.mm58 ? _width58mm : _width80mm;

  double get _baseFontSize {
    const sizes = [9.0, 11.0, 13.0, 15.0];
    return sizes[(config.fontSize - 1).clamp(0, 3)];
  }

  static String _abreviarNombreProducto(String input) {
    var s = input.trim();
    if (s.isEmpty) return s;
    s = s.replaceAll(RegExp(r'\s+'), ' ');
    s = s.replaceAllMapped(
      RegExp(r'(\d+)\s*([a-zA-Z]+)'),
      (m) => '${m[1]} ${m[2]}',
    );
    final tokens = s.split(' ').where((t) => t.isNotEmpty).toList();
    if (tokens.length < 2) return s;
    final firstLetters = tokens.first.replaceAll(RegExp(r'[^a-zA-Z]'), '');
    if (firstLetters.isEmpty) return s;
    final acronymRaw =
        firstLetters.length >= 3 ? firstLetters.substring(0, 3) : firstLetters;
    final acronym = '${acronymRaw.toUpperCase()}.';
    final parts = <String>[acronym];
    for (final t in tokens.sublist(1)) {
      if (t.toUpperCase() == 'GR') {
        parts.add('Gr');
      } else if (RegExp(r'^[a-zA-Z]+$').hasMatch(t)) {
        parts.add(t.toUpperCase());
      } else {
        parts.add(t);
      }
    }
    return parts.join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final now = DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());
    final cupFormat = NumberFormat('#,##0.##', 'es');
    final fs = _baseFontSize;

    return Center(
      child: CustomPaint(
        painter: _ReceiptPaperPainter(),
        child: Container(
          width: _receiptWidth,
          constraints: const BoxConstraints(minHeight: 120),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: DefaultTextStyle(
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: fs,
              color: Colors.black87,
              height: 1.25,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Encabezado del negocio ─────────────────────────────────
                if (config.nombreNegocio.isNotEmpty)
                  Text(
                    config.nombreNegocio,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: fs * 1.1),
                  ),
                if (config.subtitulo.isNotEmpty)
                  Text(
                    config.subtitulo,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: fs * 0.85),
                  ),
                if (config.direccion.isNotEmpty)
                  Text(
                    config.direccion,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: fs * 0.85),
                  ),
                if (config.telefono.isNotEmpty)
                  Text(
                    'Tel: ${config.telefono}',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: fs * 0.85),
                  ),

                const SizedBox(height: 5),

                // ── Datos de la venta ──────────────────────────────────────
                if (config.mostrarCliente)
                  Text('Cliente: ${nombreCliente ?? '-'}'),
                if (config.mostrarFecha) Text('Fecha: $now'),
                if (config.mostrarNumeroVenta)
                  Text('# ${config.numeroInicialVenta}'),
                if (config.mostrarTipoVenta)
                  const Text('Tipo: MINORISTA'),

                const SizedBox(height: 4),
                Text('-' * 20),
                _buildRow('Descripcion', 'Precio', 'Subt.', bold: true),
                Text('-' * 20),

                // ── Ítems ──────────────────────────────────────────────────
                if (items != null && items!.isNotEmpty)
                  ...items!.map((i) => _buildItemRow(i, cupFormat))
                else
                  _buildRow('1 Producto ejemplo', '100', '100'),

                const SizedBox(height: 2),
                Text('-' * 20),

                // ── Total ──────────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      Text(
                        '${cupFormat.format(total > 0 ? total : 100)} CUP',
                        style:
                            const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),

                // ── Mensaje de pie ─────────────────────────────────────────
                if (config.mensajePie.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    config.mensajePie,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: fs * 0.9),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRow(String desc, String precio, String subtotal,
      {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              desc.length > 16 ? '${desc.substring(0, 16)}..' : desc,
              style: TextStyle(
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            flex: 3,
            child: Text(
              precio,
              style: TextStyle(
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              subtotal,
              style: TextStyle(
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemRow(ReceiptPreviewItem item, NumberFormat format) {
    final subtotal = format.format(item.subtotal);
    final precio =
        item.cantidad > 0 ? format.format(item.subtotal / item.cantidad) : '0';
    final nombreAbrev = _abreviarNombreProducto(item.nombre);
    
    String desc;
    if (item.ventaPorCaja) {
      desc = '${item.cantidadDisplay} cj $nombreAbrev';
    } else if (item.ventaPorLibra) {
      desc = '${item.cantidadDisplay} lb $nombreAbrev';
    } else {
      desc = '${item.cantidad} $nombreAbrev';
    }
    return _buildRow(
      desc.length > 16 ? '${desc.substring(0, 16)}..' : desc,
      precio,
      subtotal,
    );
  }
}

class ReceiptPreviewItem {
  final String nombre;
  final int cantidad;
  final int cantidadDisplay;
  final double subtotal;
  final bool ventaPorCaja;
  final bool ventaPorLibra;

  const ReceiptPreviewItem({
    required this.nombre,
    required this.cantidad,
    this.cantidadDisplay = 0,
    required this.subtotal,
    this.ventaPorCaja = false,
    this.ventaPorLibra = false,
  });
}

/// Pintor que dibuja los bordes serrados del recibo (efecto papel térmico).
class _ReceiptPaperPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const toothH = 6.0;
    const toothW = 10.0;

    final path = Path();
    path.moveTo(0, toothH);

    for (var x = 0.0; x <= size.width + toothW; x += toothW) {
      path.lineTo((x + toothW / 2).clamp(0.0, size.width), 0);
      path.lineTo((x + toothW).clamp(0.0, size.width), toothH);
    }
    path.lineTo(size.width, toothH);
    path.lineTo(size.width, size.height - toothH);

    for (var x = size.width; x >= -toothW; x -= toothW) {
      path.lineTo((x - toothW / 2).clamp(0.0, size.width), size.height);
      path.lineTo((x - toothW).clamp(0.0, size.width), size.height - toothH);
    }
    path.lineTo(0, size.height - toothH);
    path.close();

    canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.fill);
    canvas.drawPath(
        path,
        Paint()
          ..color = Colors.grey.shade300
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.5);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
