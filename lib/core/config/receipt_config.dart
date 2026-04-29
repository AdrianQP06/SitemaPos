/// Configuración completa del recibo térmico.
/// Todos los campos son persistidos en SharedPreferences como JSON.
class ReceiptConfig {
  // ── Formato ─────────────────────────────────────────────────────────────────
  final ReceiptPaperSize paperSize;
  final int fontSize;
  final String templateName;

  // ── Textos del negocio ───────────────────────────────────────────────────────
  final String nombreNegocio;
  final String subtitulo;
  final String direccion;
  final String telefono;
  final String mensajePie;

  // ── Visibilidad de campos ────────────────────────────────────────────────────
  final bool mostrarFecha;
  final bool mostrarCliente;
  final bool mostrarNumeroVenta;
  /// Mayorista / minorista en el recibo impreso y vistas previas.
  final bool mostrarTipoVenta;

  // ── Numeración de ventas ─────────────────────────────────────────────────────
  /// Número a partir del cual se inician las ventas consecutivas.
  /// La app usa max(numeroInicialVenta, maxExistenteEnBD + 1).
  final int numeroInicialVenta;

  const ReceiptConfig({
    this.paperSize = ReceiptPaperSize.mm80,
    this.fontSize = 1,
    this.templateName = 'Default',
    this.nombreNegocio = 'GRUPO LUNA',
    this.subtitulo = 'Sistema de Venta y Control',
    this.direccion = '',
    this.telefono = '',
    this.mensajePie = 'Gracias por su compra!',
    this.mostrarFecha = true,
    this.mostrarCliente = true,
    this.mostrarNumeroVenta = true,
    this.mostrarTipoVenta = true,
    this.numeroInicialVenta = 1,
  });

  ReceiptConfig copyWith({
    ReceiptPaperSize? paperSize,
    int? fontSize,
    String? templateName,
    String? nombreNegocio,
    String? subtitulo,
    String? direccion,
    String? telefono,
    String? mensajePie,
    bool? mostrarFecha,
    bool? mostrarCliente,
    bool? mostrarNumeroVenta,
    bool? mostrarTipoVenta,
    int? numeroInicialVenta,
  }) =>
      ReceiptConfig(
        paperSize: paperSize ?? this.paperSize,
        fontSize: fontSize ?? this.fontSize,
        templateName: templateName ?? this.templateName,
        nombreNegocio: nombreNegocio ?? this.nombreNegocio,
        subtitulo: subtitulo ?? this.subtitulo,
        direccion: direccion ?? this.direccion,
        telefono: telefono ?? this.telefono,
        mensajePie: mensajePie ?? this.mensajePie,
        mostrarFecha: mostrarFecha ?? this.mostrarFecha,
        mostrarCliente: mostrarCliente ?? this.mostrarCliente,
        mostrarNumeroVenta: mostrarNumeroVenta ?? this.mostrarNumeroVenta,
        mostrarTipoVenta: mostrarTipoVenta ?? this.mostrarTipoVenta,
        numeroInicialVenta: numeroInicialVenta ?? this.numeroInicialVenta,
      );

  // ── Serialización ────────────────────────────────────────────────────────────
  Map<String, dynamic> toJson() => {
        'paperSize': paperSize.name,
        'fontSize': fontSize,
        'templateName': templateName,
        'nombreNegocio': nombreNegocio,
        'subtitulo': subtitulo,
        'direccion': direccion,
        'telefono': telefono,
        'mensajePie': mensajePie,
        'mostrarFecha': mostrarFecha,
        'mostrarCliente': mostrarCliente,
        'mostrarNumeroVenta': mostrarNumeroVenta,
        'mostrarTipoVenta': mostrarTipoVenta,
        'numeroInicialVenta': numeroInicialVenta,
      };

  factory ReceiptConfig.fromJson(Map<String, dynamic> map) => ReceiptConfig(
        paperSize: map['paperSize'] == 'mm58'
            ? ReceiptPaperSize.mm58
            : ReceiptPaperSize.mm80,
        fontSize: (map['fontSize'] as num?)?.toInt() ?? 1,
        templateName: map['templateName'] as String? ?? 'Default',
        nombreNegocio: map['nombreNegocio'] as String? ?? 'GRUPO LUNA',
        subtitulo:
            map['subtitulo'] as String? ?? 'Sistema de Venta y Control',
        direccion: map['direccion'] as String? ?? '',
        telefono: map['telefono'] as String? ?? '',
        mensajePie:
            map['mensajePie'] as String? ?? 'Gracias por su compra!',
        mostrarFecha: map['mostrarFecha'] as bool? ?? true,
        mostrarCliente: map['mostrarCliente'] as bool? ?? true,
        mostrarNumeroVenta: map['mostrarNumeroVenta'] as bool? ?? true,
        mostrarTipoVenta: map['mostrarTipoVenta'] as bool? ?? true,
        numeroInicialVenta:
            (map['numeroInicialVenta'] as num?)?.toInt() ?? 1,
      );
}

enum ReceiptPaperSize { mm58, mm80 }

extension ReceiptPaperSizeExt on ReceiptPaperSize {
  String get label => this == ReceiptPaperSize.mm58 ? '58 mm' : '80 mm';
}
