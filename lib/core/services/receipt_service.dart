import 'package:intl/intl.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart' as esc_pos;

import '../../domain/entities/index.dart';
import '../config/receipt_config.dart';
import '../utils/display_text.dart';

/// Genera bytes ESC/POS para impresora térmica de recibos.
class ReceiptService {
  static final _dateTimeFormat = DateFormat('dd/MM/yyyy HH:mm');
  static final _cupFormat = NumberFormat('#,##0.##', 'es');

  static String _formatCup(num value) => '${_cupFormat.format(value)} CUP';
  static String _formatNumber(num value) => _cupFormat.format(value);

  /// Abrevia el nombre del producto para que quepa mejor en el ticket.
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

  /// Genera los bytes ESC/POS para imprimir un recibo de venta.
  Future<List<int>> generarReciboVenta(Venta venta, ReceiptConfig config) async {
    final detalles = venta.detalles ?? [];
    final paperSize = config.paperSize == ReceiptPaperSize.mm58
        ? esc_pos.PaperSize.mm58
        : esc_pos.PaperSize.mm80;

    final profile = await esc_pos.CapabilityProfile.load();
    final generator = esc_pos.Generator(paperSize, profile);

    final textSize = config.fontSize.clamp(1, 4);
    final sizeStyle = switch (textSize) {
      1 => esc_pos.PosTextSize.size1,
      2 => esc_pos.PosTextSize.size2,
      3 => esc_pos.PosTextSize.size3,
      _ => esc_pos.PosTextSize.size4,
    };
    final styles = esc_pos.PosStyles(height: sizeStyle, width: sizeStyle);
    final boldStyles = esc_pos.PosStyles(
      bold: true,
      height: sizeStyle,
      width: sizeStyle,
    );
    final centerStyles = esc_pos.PosStyles(
      align: esc_pos.PosAlign.center,
      height: sizeStyle,
      width: sizeStyle,
    );

    List<int> bytes = [];
    bytes += generator.reset();

    // ── Encabezado del negocio ──────────────────────────────────────────────
    if (config.nombreNegocio.isNotEmpty) {
      bytes += generator.text(
        config.nombreNegocio,
        styles: centerStyles.copyWith(bold: true),
      );
    }
    if (config.subtitulo.isNotEmpty) {
      bytes += generator.text(config.subtitulo, styles: centerStyles);
    }
    if (config.direccion.isNotEmpty) {
      bytes += generator.text(config.direccion, styles: centerStyles);
    }
    if (config.telefono.isNotEmpty) {
      bytes += generator.text('Tel: ${config.telefono}', styles: centerStyles);
    }

    bytes += generator.feed(1);

    // ── Datos de la venta ──────────────────────────────────────────────────
    if (config.mostrarCliente) {
      bytes += generator.text(
        'Cliente: ${venta.cliente ?? '-'}',
        styles: styles,
      );
    }
    if (config.mostrarFecha) {
      bytes += generator.text(
        'Fecha: ${_dateTimeFormat.format(venta.fecha)}',
        styles: styles,
      );
    }
    if (config.mostrarNumeroVenta) {
      bytes += generator.text(
        '# ${venta.numeroVenta}',
        styles: styles,
      );
    }

    if (config.mostrarTipoVenta) {
      final tipoLabel =
          venta.tipoVenta == 'mayorista' ? 'MAYORISTA' : 'MINORISTA';
      bytes += generator.text('Tipo: $tipoLabel', styles: styles);
    }
    bytes += generator.text('Pago: ${venta.metodoPago.label}', styles: styles);

    bytes += generator.feed(1);
    bytes += generator.text('--------------------------------', styles: styles);

    // ── Cabecera de la tabla ───────────────────────────────────────────────
    bytes += generator.row([
      esc_pos.PosColumn(text: 'Descripcion', width: 6, styles: boldStyles),
      esc_pos.PosColumn(text: 'Precio', width: 3, styles: boldStyles),
      esc_pos.PosColumn(text: 'Subt.', width: 3, styles: boldStyles),
    ]);
    bytes += generator.text('--------------------------------', styles: styles);

    // ── Ítems ─────────────────────────────────────────────────────────────
    for (final d in detalles) {
      final nombre = cartLineProductLabel(
        nombreProducto: d.nombreProducto,
        codigoProducto: d.codigoProducto,
      );
      final nombreAbrev = _abreviarNombreProducto(nombre);
      final String desc;
      final double precioUnit;
      if (d.ventaPorCaja && d.unidadesPorCaja != null) {
        desc = '${d.cantidadDisplay} cj $nombreAbrev';
        precioUnit = d.subtotal / d.cantidadDisplay;
      } else if (d.ventaPorLibra) {
        desc = '${d.cantidadDisplay} lb $nombreAbrev';
        precioUnit = d.precioUnitario;
      } else {
        desc = '${d.cantidad} $nombreAbrev';
        precioUnit = d.precioUnitario;
      }
      final descShort = desc.length > 24 ? desc.substring(0, 24) : desc;
      final precio = _formatNumber(precioUnit);
      final subtotal = _formatNumber(d.subtotal);

      bytes += generator.row([
        esc_pos.PosColumn(text: descShort, width: 6, styles: styles),
        esc_pos.PosColumn(text: precio, width: 3, styles: styles),
        esc_pos.PosColumn(text: subtotal, width: 3, styles: styles),
      ]);
    }

    // ── Total ──────────────────────────────────────────────────────────────
    bytes += generator.text('--------------------------------', styles: styles);
    bytes += generator.row([
      esc_pos.PosColumn(text: 'Total', width: 6, styles: boldStyles),
      esc_pos.PosColumn(
          text: _formatCup(venta.total), width: 6, styles: boldStyles),
    ]);
    bytes += generator.feed(2);

    // ── Mensaje de pie ─────────────────────────────────────────────────────
    if (config.mensajePie.isNotEmpty) {
      bytes += generator.text(
        config.mensajePie,
        styles: esc_pos.PosStyles(align: esc_pos.PosAlign.center),
      );
    }

    bytes += generator.feed(2);
    bytes += generator.cut();

    return bytes;
  }
}
