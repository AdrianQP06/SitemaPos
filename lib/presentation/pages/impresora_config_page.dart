import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/config/index.dart';
import '../../core/di/index.dart';
import '../../core/services/index.dart';
import '../widgets/receipt_preview_widget.dart';

/// Pantalla para configurar el diseño del recibo térmico y la numeración de ventas.
class ImpresoraConfigPage extends StatefulWidget {
  const ImpresoraConfigPage({super.key});

  @override
  State<ImpresoraConfigPage> createState() => _ImpresoraConfigPageState();
}

class _ImpresoraConfigPageState extends State<ImpresoraConfigPage> {
  late final ImpresoraService _impresoraService;

  ReceiptConfig _config = const ReceiptConfig();
  bool _cargando = true;
  bool _guardando = false;

  // Controladores de texto — se sincronizan con _config
  late final TextEditingController _nombreCtrl;
  late final TextEditingController _subtituloCtrl;
  late final TextEditingController _direccionCtrl;
  late final TextEditingController _telefonoCtrl;
  late final TextEditingController _mensajePieCtrl;
  late final TextEditingController _numInicialCtrl;

  @override
  void initState() {
    super.initState();
    _impresoraService = sl<ImpresoraService>();
    _nombreCtrl = TextEditingController();
    _subtituloCtrl = TextEditingController();
    _direccionCtrl = TextEditingController();
    _telefonoCtrl = TextEditingController();
    _mensajePieCtrl = TextEditingController();
    _numInicialCtrl = TextEditingController();
    _cargarConfig();
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _subtituloCtrl.dispose();
    _direccionCtrl.dispose();
    _telefonoCtrl.dispose();
    _mensajePieCtrl.dispose();
    _numInicialCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarConfig() async {
    final config = await _impresoraService.getReceiptConfig();
    if (!mounted) return;
    setState(() {
      _config = config;
      _cargando = false;
      _nombreCtrl.text = config.nombreNegocio;
      _subtituloCtrl.text = config.subtitulo;
      _direccionCtrl.text = config.direccion;
      _telefonoCtrl.text = config.telefono;
      _mensajePieCtrl.text = config.mensajePie;
      _numInicialCtrl.text = config.numeroInicialVenta.toString();
    });
  }

  /// Construye un [ReceiptConfig] actualizado con los valores de los controladores.
  ReceiptConfig get _configActual => _config.copyWith(
        nombreNegocio: _nombreCtrl.text.trim(),
        subtitulo: _subtituloCtrl.text.trim(),
        direccion: _direccionCtrl.text.trim(),
        telefono: _telefonoCtrl.text.trim(),
        mensajePie: _mensajePieCtrl.text.trim(),
        numeroInicialVenta:
            int.tryParse(_numInicialCtrl.text.trim()) ?? _config.numeroInicialVenta,
      );

  void _actualizarPrevia() => setState(() {
        _config = _configActual;
      });

  Future<void> _guardar() async {
    setState(() => _guardando = true);
    try {
      final nuevaConfig = _configActual;
      await _impresoraService.saveReceiptConfig(nuevaConfig);
      if (!mounted) return;
      setState(() {
        _config = nuevaConfig;
        _guardando = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Configuración guardada'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al guardar: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  // ── UI ─────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );

    return Scaffold(
      body: Container(
        padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('lib/core/assets/img/fondo2.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: _cargando
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    _buildHeader(),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildPrevia(),
                            const SizedBox(height: 16),
                            _buildSeccionTextos(),
                            const SizedBox(height: 16),
                            _buildSeccionVisibilidad(),
                            const SizedBox(height: 16),
                            _buildSeccionNumeracion(),
                            const SizedBox(height: 16),
                            _buildSeccionFormato(),
                            const SizedBox(height: 24),
                            _buildBotonGuardar(),
                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_ios_new_outlined),
            color: AppColors.headerIcon,
          ),
          const SizedBox(width: 4),
          Text(
            'Configuración del recibo',
            style: TextStyle(
              fontSize: AppSizes.fontSizeMediumTitle(context),
              fontWeight: FontWeight.bold,
              color: AppColors.headerIcon,
            ),
          ),
        ],
      ),
    );
  }

  // ── Vista previa ────────────────────────────────────────────────────────────

  Widget _buildPrevia() {
    return _buildCard(
      icon: Icons.receipt_long,
      titulo: 'Vista previa  (${_config.paperSize.label})',
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
        ),
        child: ReceiptPreviewWidget(
          config: _config,
          nombreCliente: 'Cliente ejemplo',
          total: 1250,
          items: const [
            ReceiptPreviewItem(
              nombre: 'Producto A', cantidad: 2, cantidadDisplay: 2, subtotal: 500),
            ReceiptPreviewItem(
              nombre: 'Producto B', cantidad: 1, cantidadDisplay: 1, subtotal: 750, ventaPorCaja: true),
            ReceiptPreviewItem(
              nombre: 'Producto C', cantidad: 5, cantidadDisplay: 5, subtotal: 250, ventaPorLibra: true),
          ],
        ),
      ),
    );
  }

  // ── Textos del negocio ──────────────────────────────────────────────────────

  Widget _buildSeccionTextos() {
    return _buildCard(
      icon: Icons.store,
      titulo: 'Textos del negocio',
      child: Column(
        children: [
          _campo(
            controller: _nombreCtrl,
            label: 'Nombre del negocio',
            hint: 'Ej. GRUPO LUNA',
            onChanged: (_) => _actualizarPrevia(),
          ),
          const SizedBox(height: 12),
          _campo(
            controller: _subtituloCtrl,
            label: 'Subtítulo',
            hint: 'Ej. Sistema de Venta y Control',
            onChanged: (_) => _actualizarPrevia(),
          ),
          const SizedBox(height: 12),
          _campo(
            controller: _direccionCtrl,
            label: 'Dirección  (opcional)',
            hint: 'Ej. Calle 1 #23, La Habana',
            onChanged: (_) => _actualizarPrevia(),
          ),
          const SizedBox(height: 12),
          _campo(
            controller: _telefonoCtrl,
            label: 'Teléfono  (opcional)',
            hint: 'Ej. 5312 4567',
            keyboardType: TextInputType.phone,
            onChanged: (_) => _actualizarPrevia(),
          ),
          const SizedBox(height: 12),
          _campo(
            controller: _mensajePieCtrl,
            label: 'Mensaje al pie del recibo',
            hint: 'Ej. Gracias por su compra!',
            onChanged: (_) => _actualizarPrevia(),
          ),
        ],
      ),
    );
  }

  // ── Visibilidad de campos ───────────────────────────────────────────────────

  Widget _buildSeccionVisibilidad() {
    return _buildCard(
      icon: Icons.visibility,
      titulo: 'Campos visibles en el recibo',
      child: Column(
        children: [
          _toggle(
            label: 'Mostrar nombre del cliente',
            value: _config.mostrarCliente,
            onChanged: (v) => setState(
                () => _config = _config.copyWith(mostrarCliente: v)),
          ),
          _toggle(
            label: 'Mostrar fecha y hora',
            value: _config.mostrarFecha,
            onChanged: (v) =>
                setState(() => _config = _config.copyWith(mostrarFecha: v)),
          ),
          _toggle(
            label: 'Mostrar número de venta (#)',
            value: _config.mostrarNumeroVenta,
            onChanged: (v) => setState(
                () => _config = _config.copyWith(mostrarNumeroVenta: v)),
          ),
          _toggle(
            label: 'Mostrar tipo de venta (mayorista / minorista)',
            value: _config.mostrarTipoVenta,
            onChanged: (v) => setState(
                () => _config = _config.copyWith(mostrarTipoVenta: v)),
          ),
        ],
      ),
    );
  }

  // ── Numeración de ventas ────────────────────────────────────────────────────

  Widget _buildSeccionNumeracion() {
    return _buildCard(
      icon: Icons.tag,
      titulo: 'Numeración de ventas',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Las ventas se numeran como  # 1,  # 2,  # 3…  '
            'a partir del número que indiques aquí.\n'
            'Si ya existen ventas con un número mayor, la secuencia continúa desde ese punto.',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: 160,
            child: _campo(
              controller: _numInicialCtrl,
              label: 'Número inicial',
              hint: '1',
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) => _actualizarPrevia(),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'La próxima venta se mostrará como  '
            '# ${int.tryParse(_numInicialCtrl.text.trim()) ?? _config.numeroInicialVenta}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  // ── Formato (papel / fuente) ────────────────────────────────────────────────

  Widget _buildSeccionFormato() {
    return _buildCard(
      icon: Icons.print,
      titulo: 'Formato de impresión',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Tamaño de papel'),
          const SizedBox(height: 6),
          SegmentedButton<ReceiptPaperSize>(
            segments: ReceiptPaperSize.values
                .map((s) => ButtonSegment(value: s, label: Text(s.label)))
                .toList(),
            selected: {_config.paperSize},
            onSelectionChanged: (s) => setState(
                () => _config = _config.copyWith(paperSize: s.first)),
          ),
          const SizedBox(height: 16),
          _label('Tamaño de fuente'),
          const SizedBox(height: 6),
          Row(
            children: [
              IconButton(
                onPressed: () {
                  final n = (_config.fontSize - 1).clamp(1, 4);
                  setState(() => _config = _config.copyWith(fontSize: n));
                },
                icon: const Icon(Icons.remove_circle_outline),
              ),
              SizedBox(
                width: 36,
                child: Text(
                  '${_config.fontSize}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                onPressed: () {
                  final n = (_config.fontSize + 1).clamp(1, 4);
                  setState(() => _config = _config.copyWith(fontSize: n));
                },
                icon: const Icon(Icons.add_circle_outline),
              ),
              const SizedBox(width: 8),
              Text(
                '(${["Pequeña", "Normal", "Grande", "Muy grande"][(_config.fontSize - 1).clamp(0, 3)]})',
                style: TextStyle(
                    color: Colors.grey.shade600, fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBotonGuardar() {
    return FilledButton.icon(
      onPressed: _guardando ? null : _guardar,
      icon: _guardando
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.save),
      label: Text(_guardando ? 'Guardando...' : 'Guardar configuración'),
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
    );
  }

  // ── Helpers de UI ───────────────────────────────────────────────────────────

  Widget _buildCard({
    required IconData icon,
    required String titulo,
    required Widget child,
  }) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: Colors.white.withValues(alpha: 0.95),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: Theme.of(context).colorScheme.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  titulo,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }

  Widget _campo({
    required TextEditingController controller,
    required String label,
    String? hint,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    ValueChanged<String>? onChanged,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        isDense: true,
      ),
      onChanged: onChanged,
    );
  }

  Widget _toggle({
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile.adaptive(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(label, style: const TextStyle(fontSize: 13)),
      value: value,
      onChanged: onChanged,
    );
  }

  Widget _label(String text) {
    return Text(
      text,
      style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Colors.grey.shade700),
    );
  }
}
