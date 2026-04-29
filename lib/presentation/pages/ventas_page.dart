import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../core/config/index.dart';
import '../../core/di/index.dart';
import '../../core/services/index.dart';
import '../../core/utils/display_text.dart';
import '../../domain/entities/index.dart';
import '../bloc/venta/index.dart';
import '../widgets/index.dart';

class VentasPage extends StatelessWidget {
  const VentasPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ahora = DateTime.now();
    final inicioHoy = DateTime(ahora.year, ahora.month, ahora.day);
    final finHoy = DateTime(ahora.year, ahora.month, ahora.day, 23, 59, 59);

    return BlocProvider(
      create: (_) => VentaBloc(
        getVentasUseCase: sl(),
        getVentasPorFechaUseCase: sl(),
        crearVentaUseCase: sl(),
        actualizarVentaUseCase: sl(),
        getSiguienteNumeroVentaUseCase: sl(),
        eliminarVentaUseCase: sl(),
      )..add(LoadVentasPorFecha(inicio: inicioHoy, fin: finHoy)),
      child: const _VentasView(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _VentasView extends StatefulWidget {
  const _VentasView();

  @override
  State<_VentasView> createState() => _VentasViewState();
}

class _VentasViewState extends State<_VentasView> {
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  final Map<int, int> _conteoBilletes = {};
  DateTime? _fechaInicio;
  DateTime? _fechaFin;
  bool _filtrandoPorFecha = false;
  bool _eliminandoVenta = false;

  static final _dateFmt = DateFormat('dd/MM/yyyy');
  static final _timeFmt = DateFormat('HH:mm');
  static final _cupFmt = NumberFormat('#,##0.##', 'es');

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocusNode.unfocus();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  // ── Acciones ───────────────────────────────────────────────────────────────

  void _cargarHoy() {
    final ahora = DateTime.now();
    final ini = DateTime(ahora.year, ahora.month, ahora.day);
    final fin = DateTime(ahora.year, ahora.month, ahora.day, 23, 59, 59);
    setState(() {
      _fechaInicio = null;
      _fechaFin = null;
      _filtrandoPorFecha = false;
      _searchController.clear();
    });
    _searchFocusNode.unfocus();
    context.read<VentaBloc>().add(LoadVentasPorFecha(inicio: ini, fin: fin));
  }

  void _cargarSemana() {
    final ahora = DateTime.now();
    final ini = ahora.subtract(Duration(days: ahora.weekday - 1));
    setState(() {
      _fechaInicio = DateTime(ini.year, ini.month, ini.day);
      _fechaFin = null;
      _filtrandoPorFecha = false;
      _searchController.clear();
    });
    _searchFocusNode.unfocus();
    context.read<VentaBloc>().add(LoadVentasPorFecha(
      inicio: DateTime(ini.year, ini.month, ini.day),
      fin: DateTime(ahora.year, ahora.month, ahora.day, 23, 59, 59),
    ));
  }

  void _cargarMes() {
    final ahora = DateTime.now();
    final ini = DateTime(ahora.year, ahora.month, 1);
    setState(() {
      _fechaInicio = ini;
      _fechaFin = null;
      _filtrandoPorFecha = false;
      _searchController.clear();
    });
    _searchFocusNode.unfocus();
    context.read<VentaBloc>().add(LoadVentasPorFecha(
      inicio: ini,
      fin: DateTime(ahora.year, ahora.month, ahora.day, 23, 59, 59),
    ));
  }

  void _aplicarFiltroFechas() {
    if (_fechaInicio == null || _fechaFin == null) return;
    setState(() => _filtrandoPorFecha = true);
    context.read<VentaBloc>().add(LoadVentasPorFecha(
      inicio: DateTime(
          _fechaInicio!.year, _fechaInicio!.month, _fechaInicio!.day),
      fin: DateTime(
          _fechaFin!.year, _fechaFin!.month, _fechaFin!.day, 23, 59, 59),
    ));
  }

  Future<void> _seleccionarFecha({required bool esInicio}) async {
    final d = await showDatePicker(
      context: context,
      initialDate: esInicio
          ? (_fechaInicio ?? DateTime.now())
          : (_fechaFin ?? DateTime.now()),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (d == null || !mounted) return;
    setState(() => esInicio ? _fechaInicio = d : _fechaFin = d);
  }

  List<Venta> _filtrarVentas(List<Venta> ventas) {
    final q = _searchController.text.toLowerCase().trim();
    if (q.isEmpty) return ventas;
    return ventas.where((v) {
      if (v.numeroVenta.toLowerCase().contains(q)) return true;
      if (v.cliente?.toLowerCase().contains(q) ?? false) return true;
      if (v.metodoPago.label.toLowerCase().contains(q)) return true;
      if (q.startsWith('#') && v.numeroVenta.contains(q.substring(1))) return true;
      return false;
    }).toList();
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return BlocListener<VentaBloc, VentaState>(
      listener: (context, state) {
        if (state is VentaEliminada) {
          setState(() => _eliminandoVenta = false);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Venta eliminada y stock revertido'),
            backgroundColor: Colors.green,
          ));
        } else if (state is VentaError && _eliminandoVenta) {
          setState(() => _eliminandoVenta = false);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('No se pudo eliminar la venta: ${state.message}'),
            backgroundColor: Colors.red,
          ));
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildFiltros(context),
          Expanded(
            child: BlocBuilder<VentaBloc, VentaState>(
              builder: (context, state) {
                if (state is VentaLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state is VentaError) {
                  return _buildError(context, state.message);
                }
                if (state is VentaLoaded) {
                  final ventas = _filtrarVentas(state.ventas);
                  return Column(
                    children: [
                      _buildContadores(context, ventas),
                      Expanded(child: _buildLista(context, ventas)),
                    ],
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── Filtros ────────────────────────────────────────────────────────────────

  Widget _buildFiltros(BuildContext context) {
    final puedeAplicar = _fechaInicio != null && _fechaFin != null;

    return Container(
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(
        AppSizes.responsivePadding(context),
        AppSizes.gapSmall(context),
        AppSizes.responsivePadding(context),
        AppSizes.gapSmall(context),
      ),
      child: Column(
        children: [
          // Buscador
          TextField(
            controller: _searchController,
            focusNode: _searchFocusNode,
            autofocus: false,
            onTapOutside: (_) => _searchFocusNode.unfocus(),
            decoration: InputDecoration(
              hintText: 'Buscar por # venta o cliente...',
              prefixIcon: const Icon(Icons.search, size: 20),
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              filled: true,
              fillColor: Colors.grey.shade50,
              suffixIcon: _searchController.text.trim().isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        _searchFocusNode.unfocus();
                      },
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 8),
          // Rango de fechas + botones
          Row(
            children: [
              Expanded(
                child: _buildDateChip(
                  label: _fechaInicio != null
                      ? _dateFmt.format(_fechaInicio!)
                      : 'Desde',
                  isPlaceholder: _fechaInicio == null,
                  onTap: () => _seleccionarFecha(esInicio: true),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildDateChip(
                  label: _fechaFin != null
                      ? _dateFmt.format(_fechaFin!)
                      : 'Hasta',
                  isPlaceholder: _fechaFin == null,
                  onTap: () => _seleccionarFecha(esInicio: false),
                ),
              ),
              const SizedBox(width: 6),
              if (puedeAplicar)
                FilledButton(
                  onPressed: _aplicarFiltroFechas,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Filtrar', style: TextStyle(fontSize: 13)),
                ),
              TextButton(
                onPressed: _cargarSemana,
                style: TextButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Semana', style: TextStyle(fontSize: 12)),
              ),
              TextButton(
                onPressed: _cargarMes,
                style: TextButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Mes', style: TextStyle(fontSize: 12)),
              ),
              TextButton(
                onPressed: _cargarHoy,
                style: TextButton.styleFrom(
                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text('Hoy',
                    style: TextStyle(fontSize: 12, color: AppColors.primary)),
              ),
              IconButton(
                onPressed: () => _mostrarConteoBilletes(context),
                icon: const Icon(Icons.calculate_outlined),
                tooltip: 'Conteo de caja',
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                  foregroundColor: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDateChip({
    required String label,
    required bool isPlaceholder,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(10),
          color: Colors.grey.shade50,
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today,
                size: 13,
                color: isPlaceholder
                    ? Colors.grey.shade400
                    : AppColors.primary),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: isPlaceholder ? Colors.grey.shade500 : Colors.black87,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Contadores ─────────────────────────────────────────────────────────────

  Widget _buildContadores(BuildContext context, List<Venta> ventas) {
    final efectivo = ventas
        .where((v) => v.metodoPago == MetodoPago.cup)
        .fold<double>(0, (s, v) => s + v.total);
    final transferencias = ventas
        .where((v) => v.metodoPago == MetodoPago.transferencia)
        .fold<double>(0, (s, v) => s + v.total);
    final totalCaja = efectivo + transferencias;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSizes.responsivePadding(context),
        AppSizes.gapSmall(context),
        AppSizes.responsivePadding(context),
        4,
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildContadorCard(
              icon: Icons.payments_outlined,
              color: Colors.green.shade700,
              label: 'Efectivo',
              valor: '\$ ${_cupFmt.format(efectivo)} CUP',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _buildContadorCard(
              icon: Icons.account_balance_outlined,
              color: Colors.indigo.shade700,
              label: 'Transferencias',
              valor: '\$ ${_cupFmt.format(transferencias)} CUP',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _buildContadorCard(
              icon: Icons.savings_outlined,
              color: AppColors.primary,
              label: 'Total en caja',
              valor: '\$ ${_cupFmt.format(totalCaja)} CUP',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContadorCard({
    required IconData icon,
    required Color color,
    required String label,
    required String valor,
  }) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withValues(alpha: 0.2)),
      ),
      color: color.withValues(alpha: 0.06),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 17),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500),
                  ),
                  Text(
                    valor,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: color),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Lista ──────────────────────────────────────────────────────────────────

  Widget _buildLista(BuildContext context, List<Venta> ventas) {
    if (ventas.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long_outlined,
                size: 60, color: Colors.grey.shade300),
            const SizedBox(height: 14),
            Text(
              _searchController.text.trim().isNotEmpty
                  ? 'Sin resultados para "${_searchController.text.trim()}"'
                  : _filtrandoPorFecha
                      ? 'No hay ventas en ese período'
                      : 'No hay ventas hoy',
              style:
                  TextStyle(color: Colors.grey.shade500, fontSize: 15),
              textAlign: TextAlign.center,
            ),
            if (_filtrandoPorFecha || _searchController.text.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: _cargarHoy,
                icon: const Icon(Icons.today, size: 16),
                label: const Text('Ver ventas de hoy'),
              ),
            ],
          ],
        ),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.responsivePadding(context),
        vertical: AppSizes.gapSmall(context),
      ),
      itemCount: ventas.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (ctx, i) => _buildVentaRow(ctx, ventas[i]),
    );
  }

  Widget _buildVentaRow(BuildContext context, Venta venta) {
    final esMayorista = venta.tipoVenta == 'mayorista';
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      color: Colors.white,
      child: InkWell(
        onTap: () => _mostrarPreviewTicket(context, venta),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Izquierda: número + tipo + cliente + fecha
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: primaryColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '#${venta.numeroVenta}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: primaryColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 3),
                          decoration: BoxDecoration(
                            color: esMayorista
                                ? Colors.purple.shade50
                                : Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            esMayorista ? 'Mayorista' : 'Minorista',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: esMayorista
                                  ? Colors.purple.shade700
                                  : Colors.blue.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    _buildProductosResumen(venta),
                    const SizedBox(height: 2),
                    Text(
                      '${_dateFmt.format(venta.fecha)} · ${_timeFmt.format(venta.fecha)}',
                      style: TextStyle(
                          fontSize: 11, color: Colors.grey.shade500),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Derecha: método + total + acciones
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildMethodBadge(venta.metodoPago),
                  const SizedBox(height: 4),
                  Text(
                    '\$ ${_cupFmt.format(venta.total)}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Ver ticket',
                        style: TextStyle(
                            fontSize: 10, color: Colors.grey.shade400),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 28,
                        width: 28,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          iconSize: 18,
                          icon: const Icon(Icons.print_outlined),
                          color: Colors.grey.shade500,
                          tooltip: 'Imprimir',
                          onPressed: () =>
                              _imprimirVenta(context, venta),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMethodBadge(MetodoPago metodo) {
    final (color, icon) = switch (metodo) {
      MetodoPago.cup =>
        (Colors.green.shade700, Icons.payments_outlined),
      MetodoPago.transferencia =>
        (Colors.indigo.shade700, Icons.account_balance_outlined),
      MetodoPago.owner =>
        (Colors.teal.shade700, Icons.person_outline),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 3),
        Text(
          metodo.label,
          style: TextStyle(
              fontSize: 11, color: color, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _buildProductosResumen(Venta venta) {
    final detalles = venta.detalles ?? [];
    if (detalles.isEmpty) {
      return Text(
        'Sin productos',
        style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
      );
    }

    final nombresProductos = detalles
        .take(3)
        .map((d) {
          final nombre = d.nombreProducto;
          return (nombre != null && nombre.isNotEmpty)
              ? nombre
              : 'Producto #${d.productoId.substring(0, 6)}';
        })
        .toList();

    final texto = nombresProductos.join(', ');
    final tieneMas = detalles.length > 3;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tieneMas ? '$texto (+${detalles.length - 3})' : texto,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (venta.pagado != null || venta.vuelto != null)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Row(
              children: [
                Icon(Icons.swap_horiz, size: 11, color: Colors.green.shade700),
                const SizedBox(width: 3),
                Text(
                  'Pagó: \$ ${_cupFmt.format(venta.pagado ?? venta.total)}',
                  style: TextStyle(fontSize: 10, color: Colors.green.shade700),
                ),
                if (venta.vuelto != null && venta.vuelto! > 0) ...[
                  const SizedBox(width: 6),
                  Text(
                    '| Vuelto: \$ ${_cupFmt.format(venta.vuelto)}',
                    style: TextStyle(fontSize: 10, color: Colors.orange.shade700),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  // ── Acciones sobre una venta ───────────────────────────────────────────────

  void _mostrarPreviewTicket(BuildContext context, Venta venta) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _TicketPreviewSheet(
        venta: venta,
        onEliminar: () => _eliminarVenta(context, venta),
        onEditar: () => _editarVenta(context, venta),
      ),
    );
  }

  Future<void> _editarVenta(BuildContext context, Venta venta) async {
    final credencial = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _PinConfirmDialog(
        mensaje:
            'Ingrese código para editar la venta #${venta.numeroVenta}\n\nClave maestra permitida: 4821LUNA',
      ),
    );
    if (credencial == null || !context.mounted) return;
    final seguridadService = sl<SeguridadService>();
    final esValido = await seguridadService.verificarCredencial(credencial);
    if (!esValido) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Clave incorrecta. No se editó la venta.'),
        backgroundColor: Colors.red,
      ));
      return;
    }
    if (!context.mounted) return;
    final resultado = await showDialog<_VentaEdicionResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _EditarVentaDialog(venta: venta),
    );
    if (resultado == null || !context.mounted) return;
    context.read<VentaBloc>().add(
          UpdateVentaCompleta(
            venta: resultado.venta,
            detalles: resultado.detalles,
          ),
        );
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Venta actualizada correctamente'),
      backgroundColor: Colors.green,
    ));
  }

  Future<void> _eliminarVenta(BuildContext context, Venta venta) async {
    final pinCorrecto = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _PinConfirmDialog(
        mensaje: 'Ingrese el PIN para eliminar la venta #${venta.numeroVenta}\n\nEsto revertirá el stock de ${venta.detalles?.length ?? 0} productos.',
      ),
    );
    if (pinCorrecto == null || !context.mounted) return;

    final seguridadService = sl<SeguridadService>();
    final esValido = await seguridadService.verificarCredencial(pinCorrecto);
    if (!esValido) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Clave incorrecta. No se eliminó la venta.'),
        backgroundColor: Colors.red,
      ));
      return;
    }

    if (!context.mounted) return;
    setState(() => _eliminandoVenta = true);
    context.read<VentaBloc>().add(DeleteVenta(venta.id));
  }

  Future<void> _imprimirVenta(BuildContext context, Venta venta) async {
    final impresoraService = sl<ImpresoraService>();
    final receiptService = sl<ReceiptService>();

    try {
      var printer = await impresoraService.getSavedPrinter();
      if (printer != null) {
        try {
          await impresoraService.connect(printer);
        } catch (_) {
          printer = null;
        }
      }

      if (printer == null) {
        if (!context.mounted) return;
        await impresoraService.startScan();
        if (!context.mounted) return;
        final conectado = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) =>
              BuscarImpresorasDialog(impresoraService: impresoraService),
        );
        await impresoraService.stopScan();
        if (conectado != true) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('Impresión cancelada'),
                backgroundColor: Colors.orange));
          }
          return;
        }
        printer = await impresoraService.getSavedPrinter();
      }

      if (printer == null) return;
      final config = await impresoraService.getReceiptConfig();
      final bytes = await receiptService.generarReciboVenta(venta, config);
      await impresoraService.printData(printer, bytes);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Recibo impreso correctamente'),
            backgroundColor: Colors.green));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error al imprimir: $e'),
            backgroundColor: Colors.red));
      }
    }
  }

  void _mostrarConteoBilletes(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ConteoBilletesSheet(
        conteoInicial: _conteoBilletes,
        onChanged: (nuevoConteo) {
          _conteoBilletes
            ..clear()
            ..addAll(nuevoConteo);
        },
      ),
    );
  }

  // ── Error ──────────────────────────────────────────────────────────────────

  Widget _buildError(BuildContext context, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 48, color: Colors.red.shade300),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _cargarHoy,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Modal: vista previa del ticket
// ─────────────────────────────────────────────────────────────────────────────

class _TicketPreviewSheet extends StatefulWidget {
  final Venta venta;
  final VoidCallback onEliminar;
  final VoidCallback onEditar;

  const _TicketPreviewSheet({
    required this.venta,
    required this.onEliminar,
    required this.onEditar,
  });

  @override
  State<_TicketPreviewSheet> createState() => _TicketPreviewSheetState();
}

class _TicketPreviewSheetState extends State<_TicketPreviewSheet> {
  bool _imprimiendo = false;

  Future<void> _imprimir() async {
    if (_imprimiendo) return;
    setState(() => _imprimiendo = true);

    final impresoraService = sl<ImpresoraService>();
    final receiptService = sl<ReceiptService>();

    try {
      var printer = await impresoraService.getSavedPrinter();
      if (printer != null) {
        try {
          await impresoraService.connect(printer);
        } catch (_) {
          printer = null;
        }
      }

      if (printer == null) {
        if (!mounted) return;
        await impresoraService.startScan();
        if (!mounted) return;
        final conectado = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => BuscarImpresorasDialog(
              impresoraService: impresoraService),
        );
        await impresoraService.stopScan();
        if (conectado != true) {
          if (mounted) setState(() => _imprimiendo = false);
          return;
        }
        printer = await impresoraService.getSavedPrinter();
      }

      if (printer == null) {
        if (mounted) setState(() => _imprimiendo = false);
        return;
      }

      final config = await impresoraService.getReceiptConfig();
      final bytes =
          await receiptService.generarReciboVenta(widget.venta, config);
      await impresoraService.printData(printer, bytes);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Recibo impreso correctamente'),
            backgroundColor: Colors.green));
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _imprimiendo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.88;
    final venta = widget.venta;
    final dateFmt = DateFormat('dd/MM/yyyy HH:mm');

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: Color(0xFFF8F9FA),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Manejador
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 4),
            width: 40, height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Encabezado
          Container(
            color: Colors.white,
            padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.receipt_long_outlined,
                      color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Venta #${venta.numeroVenta}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      Text(
                        dateFmt.format(venta.fecha),
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: _imprimiendo ? null : _imprimir,
                  icon: _imprimiendo
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child:
                              CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.print_outlined, size: 16),
                  label:
                      Text(_imprimiendo ? 'Imprimiendo...' : 'Imprimir'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Detalles completos de la venta
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: _VentaDetalleView(venta: venta),
            ),
          ),

          // Botón eliminar
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onEditar();
                    },
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Editar venta'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onEliminar();
                    },
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    label: const Text('Eliminar venta'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Botón cerrar
          Container(
            color: Colors.white,
            padding: EdgeInsets.fromLTRB(
                16, 0, 16, 16 + MediaQuery.of(context).padding.bottom),
            child: SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cerrar'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Widget: detalle visual completo de la venta
// ─────────────────────────────────────────────────────────────────────────────

class _VentaDetalleView extends StatelessWidget {
  final Venta venta;

  const _VentaDetalleView({
    required this.venta,
  });

  static final _dateFmt = DateFormat('dd/MM/yyyy HH:mm');
  static final _numFmt = NumberFormat('#,##0.##', 'es');

  @override
  Widget build(BuildContext context) {
    final detalles = venta.detalles ?? [];
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Detalles de la venta',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 10),
          _buildInfoRow('No. venta', venta.numeroVenta),
          _buildInfoRow('Fecha y hora', _dateFmt.format(venta.fecha)),
          _buildInfoRow('Cliente', venta.cliente?.trim().isNotEmpty == true ? venta.cliente! : '-'),
          _buildInfoRow('Vendedor', venta.vendedor?.trim().isNotEmpty == true ? venta.vendedor! : '-'),
          _buildInfoRow('Método de pago', venta.metodoPago.label),
          _buildInfoRow('Pagado', '${_numFmt.format(venta.pagado ?? venta.total)} CUP'),
          _buildInfoRow('Vuelto', '${_numFmt.format(venta.vuelto ?? 0)} CUP'),
          _buildInfoRow('Subtotal', '${_numFmt.format(venta.subtotal)} CUP'),
          _buildInfoRow('Descuento', '${_numFmt.format(venta.descuento)} CUP'),
          _buildInfoRow('Total', '${_numFmt.format(venta.total)} CUP', destacado: true),
          const SizedBox(height: 12),
          Text(
            'Productos (${detalles.length})',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (detalles.isEmpty)
            Text('Sin detalles', style: TextStyle(color: Colors.grey.shade600))
          else
            ...detalles.map((d) {
              final nombre = cartLineProductLabel(
                nombreProducto: d.nombreProducto,
                codigoProducto: d.codigoProducto,
              );
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F9FA),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text('Cantidad: ${d.ventaPorCaja ? d.cantidadDisplay : d.cantidad}'),
                    Text('Precio unitario: ${_numFmt.format(d.precioUnitario)} CUP'),
                    Text('Subtotal: ${_numFmt.format(d.subtotal)} CUP'),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String valor, {bool destacado = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              valor,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: destacado ? FontWeight.bold : FontWeight.w600,
                color: destacado ? AppColors.primary : Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Modal: Conteo de billetes
// ─────────────────────────────────────────────────────────────────────────────

class _ConteoBilletesSheet extends StatefulWidget {
  final Map<int, int> conteoInicial;
  final ValueChanged<Map<int, int>> onChanged;

  const _ConteoBilletesSheet({
    required this.conteoInicial,
    required this.onChanged,
  });

  @override
  State<_ConteoBilletesSheet> createState() => _ConteoBilletesSheetState();
}

class _ConteoBilletesSheetState extends State<_ConteoBilletesSheet> {
  static const _denominaciones = [1000, 500, 200, 100, 50, 20, 10, 5];
  late final Map<int, int> _conteo;
  late final Map<int, TextEditingController> _controllers;

  static final _cupFmt = NumberFormat('#,##0', 'es');

  int get _total => _denominaciones.fold(
        0,
        (sum, d) => sum + (d * (_conteo[d] ?? 0)),
      );

  @override
  void initState() {
    super.initState();
    _conteo = Map<int, int>.from(widget.conteoInicial);
    _controllers = {
      for (final denom in _denominaciones)
        denom: TextEditingController(text: '${_conteo[denom] ?? 0}'),
    };
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _notificarCambio() {
    widget.onChanged(Map<int, int>.from(_conteo));
  }

  void _setCantidad(int denominacion, int nuevaCantidad) {
    final safe = nuevaCantidad < 0 ? 0 : nuevaCantidad;
    setState(() {
      if (safe == 0) {
        _conteo.remove(denominacion);
      } else {
        _conteo[denominacion] = safe;
      }
      _controllers[denominacion]?.text = '$safe';
    });
    _notificarCambio();
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.75;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: Color(0xFFF8F9FA),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 4),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.calculate_outlined,
                      color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Conteo de Caja',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      Text(
                        'Ingrese la cantidad de cada denominación',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Limpiar todo',
                  onPressed: () {
                    setState(() {
                      _conteo.clear();
                      for (final denom in _denominaciones) {
                        _controllers[denom]?.text = '0';
                      }
                    });
                    _notificarCambio();
                  },
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  for (final denom in _denominaciones)
                    _buildBilleteRow(denom),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'TOTAL',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          '\$ ${_cupFmt.format(_total)} CUP',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            color: Colors.white,
            padding: EdgeInsets.fromLTRB(
                16, 10, 16, 16 + MediaQuery.of(context).padding.bottom),
            child: SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cerrar'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBilleteRow(int denominacion) {
    final cantidad = _conteo[denominacion] ?? 0;
    final subtotal = denominacion * cantidad;
    final controller = _controllers[denominacion]!;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.green.shade200),
            ),
            alignment: Alignment.center,
            child: Text(
              '$denominacion',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Colors.green.shade700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$denominacion CUP',
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                  ),
                ),
                if (subtotal > 0)
                  Text(
                    '= ${_cupFmt.format(subtotal)} CUP',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed:
                    cantidad > 0 ? () => _setCantidad(denominacion, cantidad - 1) : null,
                icon: const Icon(Icons.remove_circle_outline),
                iconSize: 22,
                color: Colors.red.shade400,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              ),
              SizedBox(
                width: 58,
                child: TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 8),
                    border: OutlineInputBorder(),
                  ),
                  onTap: () => controller.selection = TextSelection(
                    baseOffset: 0,
                    extentOffset: controller.text.length,
                  ),
                  onChanged: (value) {
                    final parsed = int.tryParse(value.trim()) ?? 0;
                    if ((_conteo[denominacion] ?? 0) == parsed) return;
                    _setCantidad(denominacion, parsed);
                  },
                ),
              ),
              IconButton(
                onPressed: () => _setCantidad(denominacion, cantidad + 1),
                icon: const Icon(Icons.add_circle_outline),
                iconSize: 22,
                color: AppColors.primary,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VentaEdicionResult {
  final Venta venta;
  final List<VentaDetalle> detalles;
  const _VentaEdicionResult({required this.venta, required this.detalles});
}

class _EditarVentaDialog extends StatefulWidget {
  final Venta venta;
  const _EditarVentaDialog({required this.venta});

  @override
  State<_EditarVentaDialog> createState() => _EditarVentaDialogState();
}

class _EditarVentaDialogState extends State<_EditarVentaDialog> {
  late final TextEditingController _clienteController;
  late MetodoPago _metodoPago;
  late String _estado;
  late final List<_EditableDetalle> _detalles;
  static final _cupFmt = NumberFormat('#,##0.##', 'es');

  @override
  void initState() {
    super.initState();
    _clienteController = TextEditingController(text: widget.venta.cliente ?? '');
    _metodoPago = widget.venta.metodoPago;
    _estado = widget.venta.estado;
    _detalles = (widget.venta.detalles ?? [])
        .map((d) => _EditableDetalle.fromVentaDetalle(d))
        .toList();
  }

  @override
  void dispose() {
    _clienteController.dispose();
    super.dispose();
  }

  double get _total =>
      _detalles.fold<double>(0, (sum, d) => sum + (d.cantidad * d.precioUnitario));

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return AlertDialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: AppSizes.responsivePadding(context),
        vertical: AppSizes.gapSmall(context),
      ),
      title: const Text('Editar venta'),
      content: SizedBox(
        width: media.size.width < 700 ? media.size.width * 0.92 : 620,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: media.size.height - media.viewInsets.bottom - 100,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _clienteController,
                  decoration: const InputDecoration(
                    labelText: 'Cliente',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<MetodoPago>(
                  initialValue: _metodoPago,
                  decoration: const InputDecoration(
                    labelText: 'Método de pago',
                    border: OutlineInputBorder(),
                  ),
                  items: MetodoPago.values
                      .map((m) => DropdownMenuItem(value: m, child: Text(m.label)))
                      .toList(),
                  onChanged: (v) => setState(() => _metodoPago = v ?? MetodoPago.cup),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _estado,
                  decoration: const InputDecoration(
                    labelText: 'Estado',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'completada', child: Text('Completada')),
                    DropdownMenuItem(value: 'pendiente', child: Text('Pendiente')),
                  ],
                  onChanged: (v) => setState(() => _estado = v ?? 'completada'),
                ),
                const SizedBox(height: 12),
                const Text('Detalles', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                for (var i = 0; i < _detalles.length; i++) _buildDetalleItem(i),
                const SizedBox(height: 8),
                Text(
                  'Total: ${_cupFmt.format(_total)} CUP',
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontWeight: FontWeight.bold),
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
          onPressed: _detalles.isEmpty
              ? null
              : () {
                  final venta = Venta(
                    id: widget.venta.id,
                    numeroVenta: widget.venta.numeroVenta,
                    fecha: widget.venta.fecha,
                    total: _total,
                    subtotal: _total,
                    descuento: widget.venta.descuento,
                    cliente: _clienteController.text.trim().isEmpty
                        ? null
                        : _clienteController.text.trim(),
                    vendedor: widget.venta.vendedor,
                    estado: _estado,
                    notas: widget.venta.notas,
                    fechaCreacion: widget.venta.fechaCreacion,
                    detalles: widget.venta.detalles,
                    tiendaId: widget.venta.tiendaId,
                    origenStock: widget.venta.origenStock,
                    origenTiendaId: widget.venta.origenTiendaId,
                    tipoVenta: widget.venta.tipoVenta,
                    metodoPago: _metodoPago,
                    pagado: _estado == 'pendiente' ? 0 : _total,
                    vuelto: 0,
                  );
                  final detalles = _detalles.asMap().entries.map((e) {
                    final d = e.value;
                    return VentaDetalle(
                      id: d.id,
                      ventaId: widget.venta.id,
                      productoId: d.productoId,
                      nombreProducto: d.nombreProducto,
                      codigoProducto: d.codigoProducto,
                      cantidad: d.cantidad,
                      precioUnitario: d.precioUnitario,
                      subtotal: d.cantidad * d.precioUnitario,
                      descuento: d.descuento,
                      ventaPorCaja: d.ventaPorCaja,
                      ventaPorLibra: d.ventaPorLibra,
                      unidadesPorCaja: d.unidadesPorCaja,
                    );
                  }).toList();
                  Navigator.of(context).pop(
                    _VentaEdicionResult(venta: venta, detalles: detalles),
                  );
                },
          child: const Text('Guardar cambios'),
        ),
      ],
    );
  }

  Widget _buildDetalleItem(int index) {
    final item = _detalles[index];
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FA),
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.nombreProducto ?? 'Producto',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: '${item.cantidad}',
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Cantidad',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) {
                    final n = int.tryParse(v) ?? 0;
                    setState(() => item.cantidad = n <= 0 ? 1 : n);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  initialValue: item.precioUnitario.toStringAsFixed(2),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Precio unitario',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) {
                    final n = double.tryParse(v.replaceAll(',', '.')) ?? 0;
                    setState(() => item.precioUnitario = n < 0 ? 0 : n);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EditableDetalle {
  final String id;
  final String productoId;
  final String? nombreProducto;
  final String? codigoProducto;
  int cantidad;
  double precioUnitario;
  final double descuento;
  final bool ventaPorCaja;
  final bool ventaPorLibra;
  final int? unidadesPorCaja;

  _EditableDetalle({
    required this.id,
    required this.productoId,
    this.nombreProducto,
    this.codigoProducto,
    required this.cantidad,
    required this.precioUnitario,
    required this.descuento,
    required this.ventaPorCaja,
    required this.ventaPorLibra,
    required this.unidadesPorCaja,
  });

  factory _EditableDetalle.fromVentaDetalle(VentaDetalle d) => _EditableDetalle(
        id: d.id,
        productoId: d.productoId,
        nombreProducto: d.nombreProducto,
        codigoProducto: d.codigoProducto,
        cantidad: d.cantidad,
        precioUnitario: d.precioUnitario,
        descuento: d.descuento,
        ventaPorCaja: d.ventaPorCaja,
        ventaPorLibra: d.ventaPorLibra,
        unidadesPorCaja: d.unidadesPorCaja,
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Diálogo de confirmación de PIN para eliminar venta
// ─────────────────────────────────────────────────────────────────────────────

class _PinConfirmDialog extends StatefulWidget {
  final String mensaje;

  const _PinConfirmDialog({required this.mensaje});

  @override
  State<_PinConfirmDialog> createState() => _PinConfirmDialogState();
}

class _PinConfirmDialogState extends State<_PinConfirmDialog> {
  final _pinController = TextEditingController();
  final _obscureText = true;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.of(context).viewInsets;
    final bottomPadding = viewInsets.bottom > 0 ? viewInsets.bottom + 8 : 16.0;
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogWidth = screenWidth < 400 ? screenWidth * 0.92 : 340.0;

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Row(
        children: [
          Icon(Icons.lock_outline, color: Colors.orange.shade700),
          const SizedBox(width: 8),
          const Expanded(child: Text('Confirmar identidad')),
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
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.mensaje),
              const SizedBox(height: 16),
              TextField(
                controller: _pinController,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) =>
                    Navigator.of(context).pop(_pinController.text),
                obscureText: _obscureText,
                decoration: InputDecoration(
                  labelText: 'PIN o contraseña',
                  hintText: 'Ingrese su clave',
                  prefixIcon: const Icon(Icons.pin),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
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
            Navigator.of(context).pop(_pinController.text);
          },
          style: FilledButton.styleFrom(
            backgroundColor: Colors.red.shade700,
          ),
          child: const Text('Confirmar'),
        ),
      ],
    );
  }
}
