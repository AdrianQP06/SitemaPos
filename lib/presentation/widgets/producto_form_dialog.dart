import 'dart:math';

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/index.dart';
import '../../domain/entities/index.dart';

enum _TipoUnidadProducto { unidad, caja }

class ProductoFormDialog extends StatefulWidget {
  final Producto? producto;
  final void Function(Producto) onSave;

  const ProductoFormDialog({super.key, this.producto, required this.onSave});

  @override
  State<ProductoFormDialog> createState() => _ProductoFormDialogState();
}

class _ProductoFormDialogState extends State<ProductoFormDialog> {
  late final TextEditingController _nombreController;
  late final TextEditingController _inicioController;
  late final TextEditingController _entradaController;
  late final TextEditingController _stockController;
  late final TextEditingController _stockMinimoController;
  late final TextEditingController _mermaController;
  late final TextEditingController _ventaController;
  late final TextEditingController _precioUSDController;
  late final TextEditingController _precioCUPController;
  late final TextEditingController _precioCostoController;
  late final TextEditingController _unidadesPorCajaController;
  late final TextEditingController _precioCajaController;

  late bool _activo;
  String? _imagenPath;
  bool _loadingImage = false;

  String? _supplierId;
  String? _supplierName;
  List<_SupplierOption> _suppliers = const [];
  bool _inicioEditable = true;
  _TipoUnidadProducto _tipoUnidadProducto = _TipoUnidadProducto.unidad;

  @override
  void initState() {
    super.initState();
    final p = widget.producto;
    _activo = p?.activo ?? true;
    _imagenPath = p?.imagenPath;
    _supplierId = p?.supplierId;
    _supplierName = p?.descripcion;
    _inicioEditable = p?.inicio == null;

    final tipoActual = p?.tipoUnidad ?? TipoUnidad.unidad;
    _tipoUnidadProducto = tipoActual == TipoUnidad.caja
        ? _TipoUnidadProducto.caja
        : _TipoUnidadProducto.unidad;

    _nombreController    = TextEditingController(text: p?.nombre ?? '');
    _inicioController    = TextEditingController(text: p?.inicio?.toString() ?? '');
    _entradaController   = TextEditingController(text: p?.entrada?.toString() ?? '');
    _stockController     = TextEditingController(text: p?.stockActual?.toString() ?? '0');
    // stock mínimo = umbral de alerta (lowStockAt en el servidor)
    _stockMinimoController = TextEditingController(text: p?.stockMinimo?.toString() ?? '');
    // merma = pérdida/descuento del movimiento (no se almacena por separado en DB)
    _mermaController     = TextEditingController(text: p?.merma?.toString() ?? '');
    _ventaController     = TextEditingController(text: p?.venta?.toString() ?? '');
    _precioUSDController = TextEditingController(text: p?.precioUSD?.toString() ?? '');
    _precioCUPController = TextEditingController(text: p?.precioVenta.toString() ?? '');
    _precioCostoController =
        TextEditingController(text: p?.precioCosto?.toString() ?? '');
    _unidadesPorCajaController =
        TextEditingController(text: p?.unidadesPorCaja?.toString() ?? '');
    _precioCajaController =
        TextEditingController(text: p?.precioCaja?.toString() ?? '');

    WidgetsBinding.instance
        .addPostFrameCallback((_) => _actualizarStockCalculado());
    WidgetsBinding.instance.addPostFrameCallback((_) => _cargarSuppliers());
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _inicioController.dispose();
    _entradaController.dispose();
    _stockController.dispose();
    _stockMinimoController.dispose();
    _mermaController.dispose();
    _ventaController.dispose();
    _precioUSDController.dispose();
    _precioCUPController.dispose();
    _precioCostoController.dispose();
    _unidadesPorCajaController.dispose();
    _precioCajaController.dispose();
    super.dispose();
  }

  // ──────────────────────────────────────────────────────────────────
  // Imagen
  // ──────────────────────────────────────────────────────────────────

  Future<void> _seleccionarImagen() async {
    setState(() => _loadingImage = true);
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 800,
        maxHeight: 800,
      );
      if (picked != null && mounted) {
        setState(() => _imagenPath = picked.path);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se pudo seleccionar la imagen: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingImage = false);
    }
  }

  // ──────────────────────────────────────────────────────────────────
  // Build
  // ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.producto != null;
    final media = MediaQuery.of(context);
    final screenWidth = media.size.width;
    final dialogWidth = screenWidth < 600 ? screenWidth * 0.92 : 640.0;
    final viewInsets = media.viewInsets;
    final bottomPadding = viewInsets.bottom > 0 ? viewInsets.bottom + 8 : 16.0;
    final maxDialogHeight = media.size.height - media.viewInsets.bottom - 48;

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      title: Row(
        children: [
          Icon(isEdit ? Icons.edit_outlined : Icons.add_box_outlined, size: 20),
          const SizedBox(width: 8),
          Text(isEdit ? 'Editar producto' : 'Nuevo producto'),
        ],
      ),
      contentPadding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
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
                // ── Imagen ──────────────────────────────────────────
                _sectionTitle('Imagen del producto'),
                _buildImagePicker(),
                const SizedBox(height: 14),

                // ── Identificación ──────────────────────────────────
                _sectionTitle('Identificación'),

                // Nombre del producto
                TextFormField(
                  controller: _nombreController,
                  decoration: _inputDecoration('Producto'),
                ),
                const SizedBox(height: 8),

                // Proveedor (supplierName en servidor)
                _buildProveedorField(),
                const SizedBox(height: 8),

                // Precios
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _precioUSDController,
                        decoration: _inputDecoration('Precio USD'),
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                              RegExp(r'^\d*\.?\d*')),
                        ],
                      ),
                    ),
                    Expanded(
                      child: TextFormField(
                        controller: _precioCUPController,
                        decoration: _inputDecoration('Precio CUP'),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _precioCostoController,
                  decoration: _inputDecoration('Precio costo (CUP)'),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
                const SizedBox(height: 8),

                // Cajas
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _unidadesPorCajaController,
                        decoration: _inputDecoration('Unidades por Caja'),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                      ),
                    ),
                    Expanded(
                      child: TextFormField(
                        controller: _precioCajaController,
                        decoration:
                            _inputDecoration('Precio mayorista por unidad'),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                  child: SegmentedButton<_TipoUnidadProducto>(
                    segments: const [
                      ButtonSegment(
                        value: _TipoUnidadProducto.unidad,
                        label: Text('Unidad'),
                        icon: Icon(Icons.numbers),
                      ),
                      ButtonSegment(
                        value: _TipoUnidadProducto.caja,
                        label: Text('Caja'),
                        icon: Icon(Icons.inventory_2_outlined),
                      ),
                    ],
                    selected: {_tipoUnidadProducto},
                    onSelectionChanged: (s) {
                      setState(() => _tipoUnidadProducto = s.first);
                    },
                  ),
                ),
                const SizedBox(height: 8),

                // Stock mínimo (lowStockAt en servidor)
                TextFormField(
                  controller: _stockMinimoController,
                  decoration: _inputDecoration('Stock mínimo (alerta)'),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
                const SizedBox(height: 8),

                // Toggle Activo / Inactivo
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                  child: SwitchListTile(
                    title: Text(
                      _activo ? 'Producto activo' : 'Producto inactivo',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _activo
                            ? Colors.green.shade700
                            : Colors.red.shade600,
                      ),
                    ),
                    subtitle: Text(
                      _activo
                          ? 'Se muestra en ventas y catálogo'
                          : 'Oculto en ventas y catálogo',
                      style: const TextStyle(fontSize: 12),
                    ),
                    secondary: Icon(
                      _activo
                          ? Icons.check_circle_outline
                          : Icons.cancel_outlined,
                      color: _activo
                          ? Colors.green.shade700
                          : Colors.red.shade600,
                    ),
                    value: _activo,
                    activeThumbColor: Colors.green.shade700,
                    onChanged: (v) => setState(() => _activo = v),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 12),

                // ── Movimientos ─────────────────────────────────────
                _sectionTitle('Movimientos'),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _inicioController,
                        decoration: _inputDecoration('Inicio'),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                        readOnly: !_inicioEditable,
                        onChanged: (_) =>
                            setState(_actualizarStockCalculado),
                      ),
                    ),
                    Expanded(
                      child: TextFormField(
                        controller: _entradaController,
                        decoration: _inputDecoration('Entrada'),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                        onChanged: (_) =>
                            setState(_actualizarStockCalculado),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _mermaController,
                        decoration: _inputDecoration('Merma'),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                        onChanged: (_) =>
                            setState(_actualizarStockCalculado),
                      ),
                    ),
                    Expanded(
                      child: TextFormField(
                        controller: _ventaController,
                        decoration: _inputDecoration('Venta'),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                        onChanged: (_) =>
                            setState(_actualizarStockCalculado),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Stock actual (calculado, solo lectura)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest
                        .withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color:
                          Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.inventory_2_outlined, size: 18),
                      const SizedBox(width: 8),
                      const Text(
                        'Stock actual',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const Spacer(),
                      Text(
                        _stockController.text,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: _guardar,
          icon: const Icon(Icons.save_outlined, size: 18),
          label: const Text('Guardar'),
        ),
      ],
    );
  }

  // ──────────────────────────────────────────────────────────────────
  // Widgets auxiliares
  // ──────────────────────────────────────────────────────────────────

  Widget _buildImagePicker() {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 90,
            height: 90,
            color: const Color(0xFFF3F4F6),
            child: _imagenPath != null && _imagenPath!.isNotEmpty
                ? Image.file(
                    File(_imagenPath!),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.broken_image_outlined,
                      size: 36,
                      color: Color(0xFFBDBDBD),
                    ),
                  )
                : const Icon(
                    Icons.image_outlined,
                    size: 36,
                    color: Color(0xFFBDBDBD),
                  ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FilledButton.tonal(
                onPressed: _loadingImage ? null : _seleccionarImagen,
                child: _loadingImage
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child:
                            CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_imagenPath != null
                        ? 'Cambiar imagen'
                        : 'Seleccionar imagen'),
              ),
              if (_imagenPath != null) ...[
                const SizedBox(height: 6),
                TextButton.icon(
                  onPressed: () =>
                      setState(() => _imagenPath = null),
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: const Text('Quitar imagen'),
                  style: TextButton.styleFrom(
                      foregroundColor: Colors.red),
                ),
              ],
              const SizedBox(height: 4),
              const Text(
                'JPG, PNG · Se mostrará en el POS',
                style:
                    TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      isDense: true,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border:
          OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    );
  }

  // ──────────────────────────────────────────────────────────────────
  // Lógica
  // ──────────────────────────────────────────────────────────────────

  /// Código interno (SKU) no visible para el usuario; se usa en BD y sync.
  String _generarCodigo(String nombre) {
    // Replica el formato del backend cuando el cliente no envía SKU:
    // AUTO- + (timeBase36 + randomBase36[8]) en mayúsculas.
    final time = DateTime.now().millisecondsSinceEpoch.toRadixString(36).toUpperCase();
    const chars = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    final rnd = Random.secure();
    final rand8 = List.generate(8, (_) => chars[rnd.nextInt(36)]).join();
    final sku = 'AUTO-$time$rand8';
    // Backend recorta a 240.
    return sku.length <= 240 ? sku : sku.substring(0, 240);
  }

  int _calcularStockActual() {
    final inicio  = int.tryParse(_inicioController.text) ?? 0;
    final entrada = int.tryParse(_entradaController.text) ?? 0;
    final merma   = int.tryParse(_mermaController.text) ?? 0;
    final venta   = int.tryParse(_ventaController.text) ?? 0;
    return inicio + entrada - merma - venta;
  }

  void _actualizarStockCalculado() {
    _stockController.text = _calcularStockActual().toString();
  }

  void _guardar() {
    final id = widget.producto?.id ?? const Uuid().v4();
    final nombreTrim = _nombreController.text.trim();
    final nombreFinal =
        nombreTrim.isEmpty ? 'Sin nombre' : nombreTrim;
    final String codigo;
    if (widget.producto != null) {
      codigo = widget.producto!.codigo;
    } else {
      codigo =
          nombreFinal != 'Sin nombre' ? _generarCodigo(nombreFinal) : const Uuid().v4();
    }

    final producto = Producto(
      id: id,
      codigo: codigo,
      nombre: nombreFinal,
      supplierId: _supplierId,
      inicio: widget.producto?.inicio != null
          ? widget.producto!.inicio
          : (_inicioController.text.trim().isEmpty
              ? null
              : int.tryParse(_inicioController.text)),
      entrada: _entradaController.text.trim().isEmpty
          ? null
          : int.tryParse(_entradaController.text),
      precioVenta:
          int.tryParse(_precioCUPController.text.trim()) ?? 0,
      precioCosto: _precioCostoController.text.trim().isEmpty
          ? null
          : int.tryParse(_precioCostoController.text.trim()),
      precioUSD: _precioUSDController.text.trim().isEmpty
          ? null
          : double.tryParse(
              _precioUSDController.text.trim().replaceAll(',', '.')),
      stockActual: _calcularStockActual(),
      stockMinimo: _stockMinimoController.text.trim().isEmpty
          ? null
          : int.tryParse(_stockMinimoController.text),
      unidadesPorCaja: _unidadesPorCajaController.text.trim().isEmpty
          ? null
          : int.tryParse(_unidadesPorCajaController.text),
      precioCaja: _precioCajaController.text.trim().isEmpty
          ? null
          : int.tryParse(_precioCajaController.text),
      merma: _mermaController.text.trim().isEmpty
          ? null
          : int.tryParse(_mermaController.text),
      venta: _ventaController.text.trim().isEmpty
          ? null
          : int.tryParse(_ventaController.text),
      unidad: _tipoUnidadProducto == _TipoUnidadProducto.caja ? 'CJA' : 'UND',
      activo: _activo,
      fechaCreacion: widget.producto?.fechaCreacion,
      fechaActualizacion: DateTime.now(),
      imagenPath: _imagenPath,
    );
    widget.onSave(producto);
  }

  Future<void> _cargarSuppliers() async {
    try {
      final db = await DatabaseHelper().database;
      final rows = await db.rawQuery('''
        SELECT DISTINCT supplier_id, descripcion
        FROM productos
        WHERE supplier_id IS NOT NULL AND TRIM(supplier_id) <> ''
        ORDER BY COALESCE(descripcion, '') ASC
      ''');
      final options = rows
          .map((r) => _SupplierOption(
                id: (r['supplier_id'] as String?)?.trim() ?? '',
                name: (r['descripcion'] as String?)?.trim() ?? '',
              ))
          .where((o) => o.id.isNotEmpty)
          .toList();

      // Si estamos editando un producto con supplierId único (no aparece en otros),
      // agregar manualmente la opción para que se muestre en el dropdown.
      if (_supplierId != null && _supplierId!.isNotEmpty) {
        final currentId = _supplierId!;
        final existsInList = options.any((o) => o.id == currentId);
        if (!existsInList) {
          options.insert(
            0,
            _SupplierOption(
              id: currentId,
              name: _supplierName ?? currentId,
            ),
          );
        }
      }

      if (!mounted) return;
      setState(() => _suppliers = options);
    } catch (_) {
      // Silencioso: si no se puede cargar, se usa solo supplierName manual.
    }
  }

  Widget _buildProveedorField() {
    final hasOptions = _suppliers.isNotEmpty;
    if (!hasOptions) {
      return TextFormField(
        decoration: _inputDecoration('Proveedor'),
      );
    }
    return DropdownButtonFormField<String?>(
      initialValue: _supplierId,
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text('Sin proveedor'),
        ),
        ..._suppliers.map(
          (s) => DropdownMenuItem<String?>(
            value: s.id,
            child: Text(s.name.isNotEmpty ? s.name : s.id),
          ),
        ),
      ],
      onChanged: hasOptions
          ? (v) => setState(() => _supplierId = v)
          : null,
      decoration: _inputDecoration('Proveedor (nomenclador)'),
    );
  }
}

class _SupplierOption {
  final String id;
  final String name;
  const _SupplierOption({required this.id, required this.name});
}
