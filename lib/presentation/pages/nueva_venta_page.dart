import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'dart:developer' as developer;

import '../../core/di/index.dart';
import '../../core/services/index.dart';
import '../../domain/entities/index.dart';
import '../bloc/carrito/index.dart';
import '../bloc/producto/index.dart';
import '../bloc/sync/sync_bloc.dart';
import '../bloc/venta/index.dart';
import '../widgets/index.dart';
import '../widgets/nueva_venta/index.dart';

class NuevaVentaPage extends StatefulWidget {
  const NuevaVentaPage({super.key});

  @override
  State<NuevaVentaPage> createState() => _NuevaVentaPageState();
}

class _NuevaVentaPageState extends State<NuevaVentaPage> {
  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => ProductoBloc(
            getProductosUseCase: sl(),
            getProductosPorUbicacionUseCase: sl(),
            searchProductosUseCase: sl(),
            searchProductosPorUbicacionUseCase: sl(),
            crearProductoUseCase: sl(),
            actualizarProductoUseCase: sl(),
            eliminarProductoUseCase: sl(),
            eliminarProductoDeTiendaUseCase: sl(),
          )..add(const LoadProductos(soloActivos: true)),
        ),
        BlocProvider(create: (_) => CarritoBloc()),
        BlocProvider(
          create: (_) => VentaBloc(
            getVentasUseCase: sl(),
            getVentasPorFechaUseCase: sl(),
            crearVentaUseCase: sl(),
            actualizarVentaUseCase: sl(),
            getSiguienteNumeroVentaUseCase: sl(),
            eliminarVentaUseCase: sl(),
          ),
        ),
      ],
      child: const _NuevaVentaView(),
    );
  }
}

class _NuevaVentaView extends StatefulWidget {
  const _NuevaVentaView();

  @override
  State<_NuevaVentaView> createState() => _NuevaVentaViewState();
}

class _NuevaVentaViewState extends State<_NuevaVentaView> {
  final _searchController = TextEditingController();
  final _clienteController = TextEditingController();
  // Bandera que recibe el valor del interruptor del CheckoutDialog.
  // Se resetea a false (ticket desactivado por defecto) tras cada venta.
  bool _imprimirAlCompletar = false;

  @override
  void initState() {
    super.initState();
    _recargarProductos();
  }

  void _recargarProductos() {
    final bloc = context.read<ProductoBloc>();
    bloc.add(const LoadProductos(soloActivos: true));
    final query = _searchController.text.trim();
    if (query.isNotEmpty) {
      bloc.add(SearchProductos(query, soloActivos: true));
    }
  }

  /// Intenta imprimir el recibo de la venta.
  ///
  /// Flujo:
  /// 1. Obtiene la impresora guardada en preferencias.
  /// 2. Intenta establecer la conexión física (connect explícito).
  ///    Si falla (impresora apagada / fuera de rango) → muestra el diádeveloper.logo
  ///    de búsqueda para conectar una nueva.
  /// 3. Si no hay impresora guardada → muestra el diádeveloper.logo directamente.
  /// 4. Si el usuario cancela el diádeveloper.logo → avisa "venta registrada sin recibo".
  /// 5. Con impresora conectada → genera bytes ESC/POS y envía a imprimir.
  Future<void> _imprimirVenta(BuildContext context, Venta venta) async {
    final impresoraService = sl<ImpresoraService>();
    var printer = await impresoraService.getSavedPrinter();

    // ── Verificar conexión física ────────────────────────────────────────────
    // getSavedPrinter() solo reconstruye el objeto desde prefs; no verifica
    // si la impresora está encendida. Por eso conectamos explícitamente.
    if (printer != null) {
      developer.log('NuevaVentaPage._imprimirVenta - verificando conexión con ${printer.name}');
      bool conectado = false;
      try {
        conectado = await impresoraService.connect(printer);
      } catch (e) {
        developer.log('NuevaVentaPage._imprimirVenta - connect error: $e', level: 900);
        conectado = false;
      }
      if (!conectado) {
        developer.log(
          'NuevaVentaPage._imprimirVenta - no se pudo conectar a ${printer.name}; '
          'abriendo diádeveloper.logo de búsqueda',
          level: 900,
        );
        printer = null; // Tratar como "sin impresora disponible"
      }
    }

    // ── Mostrar diádeveloper.logo si no hay impresora conectada ────────────────────────
    if (printer == null) {
      if (!context.mounted) return;
      try {
        await impresoraService.startScan();
      } catch (e) {
        developer.log('NuevaVentaPage._imprimirVenta - startScan error: $e', level: 900);
      }
      if (!context.mounted) return;

      final conectada = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) =>
            BuscarImpresorasDialog(impresoraService: impresoraService),
      );
      await impresoraService.stopScan();

      if (conectada != true) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  Text('Venta ${venta.numeroVenta} registrada (sin recibo)'),
            ),
          );
        }
        return;
      }

      // El diádeveloper.logo ya llamó a connect() internamente; solo recuperamos la ref.
      printer = await impresoraService.getSavedPrinter();
      if (printer == null || !context.mounted) return;
    }

    // ── Enviar a imprimir ────────────────────────────────────────────────────
    try {
      final receiptService = sl<ReceiptService>();
      final config = await impresoraService.getReceiptConfig();
      final bytes = await receiptService.generarReciboVenta(venta, config);
      await impresoraService.printData(printer, bytes);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Recibo impreso correctamente'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      developer.log('NuevaVentaPage._imprimirVenta - printData error: $e', level: 1000);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al imprimir: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _clienteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<VentaBloc, VentaState>(
          listener: (context, state) {
            if (state is VentaCreada) {
              context.read<CarritoBloc>().add(LimpiarCarrito());
              _clienteController.clear();
              context.read<ProductoBloc>().add(const LoadProductos(soloActivos: true));
              if (_imprimirAlCompletar) {
                _imprimirVenta(context, state.venta);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                        'Venta ${state.venta.numeroVenta} registrada (sin imprimir)'),
                  ),
                );
              }
              _imprimirAlCompletar = false; // Resetear al valor por defecto
            }
            if (state is VentaError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error al guardar la venta: ${state.message}'),
                  backgroundColor: Colors.red,
                  duration: const Duration(seconds: 6),
                ),
              );
            }
          },
        ),
        BlocListener<SyncBloc, SyncState>(
          listenWhen: (_, s) => s is SyncProductosPullados,
          listener: (context, _) {
            // Nuevos productos descargados del servidor → actualizar lista
            context.read<ProductoBloc>().add(const LoadProductos(soloActivos: true));
          },
        ),
      ],
      child: LayoutBuilder(
        builder: (context, constraints) {
          // >= 680px → layout POS con carrito visible a la derecha
          final isWide = constraints.maxWidth >= 680;
          return ColoredBox(
            color: const Color(0xFFF1F5F9),
            child: Padding(
              padding: EdgeInsets.all(isWide ? 12 : 10),
              child: isWide
                  ? _buildPosWideLayout(context, constraints.maxWidth)
                  : _buildPosNarrowLayout(context),
            ),
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Helpers compartidos
  // ---------------------------------------------------------------------------

  List<Producto> _filtrarProductos(List<Producto> todos) {
    return todos.where((p) => p.activo && p.tieneStock).toList()
      ..sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
  }

  Future<void> _onAddProducto(Producto p) async {
    int? stockMaximo = p.stockActual;
    try {
      final carritoBloc = context.read<CarritoBloc>();
      final carritoState = carritoBloc.state;
      if (carritoState is CarritoLoaded && stockMaximo != null) {
        final enCarrito = carritoState.items
            .where((i) => i.productoId == p.id)
            .fold<int>(0, (sum, i) => sum + i.cantidad);
        stockMaximo = (stockMaximo - enCarrito).clamp(0, stockMaximo);
      }
    } catch (_) {
      // Bloc no disponible, continuar sin restar items del carrito
    }
    if (stockMaximo != null && stockMaximo <= 0) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No hay stock disponible'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }
    final resultado = await _mostrarDialogCantidad(
      context: context,
      producto: p,
      cantidadInicial: 1,
      stockMaximo: stockMaximo,
      itemExistente: null,
    );
    if (resultado == null || resultado.cantidad <= 0) return;

    if (stockMaximo == null || stockMaximo <= 0) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No hay stock disponible'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final maxPermitido = _calcularMaxPermitido(
      resultado.ventaPorCaja,
      stockMaximo,
      p.unidadesPorCaja,
    );

    if (!context.mounted) return;

    if (resultado.cantidad > maxPermitido) {
      String msg;
      if (resultado.ventaPorCaja) {
        msg = 'Máximo $maxPermitido cajas';
      } else if (resultado.ventaPorLibra) {
        msg = 'Máximo $maxPermitido libras';
      } else {
        msg = 'Máximo $stockMaximo unidades';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    developer.log('NuevaVentaPage: adding to cart - producto=${p.nombre}, cantidad=${resultado.cantidad}, ventaPorCaja=${resultado.ventaPorCaja}, ventaPorLibra=${resultado.ventaPorLibra}', name: 'POS');
    context.read<CarritoBloc>().add(
          AgregarAlCarrito(
            producto: p,
            cantidad: resultado.cantidad,
            ventaPorCaja: resultado.ventaPorCaja,
            ventaPorLibra: resultado.ventaPorLibra,
          ),
        );
  }

  // ---------------------------------------------------------------------------
  // Layout estrecho (móvil)
  // ---------------------------------------------------------------------------

  Widget _buildPosNarrowLayout(BuildContext context) {
    return BlocBuilder<ProductoBloc, ProductoState>(
      builder: (context, productoState) {
        if (productoState is ProductoLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (productoState is! ProductoLoaded) return const SizedBox.shrink();

        final productosFiltrados = _filtrarProductos(productoState.productos);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PosTopBar(
              controller: _searchController,
              onSearchChanged: (v) => context
                  .read<ProductoBloc>()
                  .add(SearchProductos(v, soloActivos: true)),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ProductosGrid(
                productos: productosFiltrados,
                onAdd: _onAddProducto,
              ),
            ),
            const SizedBox(height: 10),
            OrdenBottomBar(
              onOpenOrden: () => _abrirOrdenBottomSheet(context),
              onCheckout: () => _abrirCheckout(context),
            ),
          ],
        );
      },
    );
  }

  Future<void> _abrirOrdenBottomSheet(BuildContext context) async {
    // showModalBottomSheet crea una nueva ruta; hay que pasar los BLoCs
    // explícitamente con BlocProvider.value para que el panel los encuentre.
    final carritoBloc = context.read<CarritoBloc>();
    final ventaBloc = context.read<VentaBloc>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: carritoBloc),
          BlocProvider.value(value: ventaBloc),
        ],
        child: SafeArea(
          child: SizedBox(
            height: MediaQuery.of(sheetContext).size.height * 0.86,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: OrdenActualPanel(
                clienteController: _clienteController,
                onCheckout: () async {
                  Navigator.of(sheetContext).pop();
                  if (context.mounted) await _abrirCheckout(context);
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Layout ancho (escritorio)
  // ---------------------------------------------------------------------------

  Widget _buildPosWideLayout(BuildContext context, double totalWidth) {
    final orderPanelWidth = totalWidth >= 900 ? 320.0 : 260.0;

    return BlocBuilder<ProductoBloc, ProductoState>(
      builder: (context, productoState) {
        if (productoState is ProductoLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (productoState is! ProductoLoaded) return const SizedBox.shrink();

        final productosFiltrados = _filtrarProductos(productoState.productos);

        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Área de productos
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PosTopBar(
                    controller: _searchController,
                    onSearchChanged: (v) => context
                  .read<ProductoBloc>()
                  .add(SearchProductos(v, soloActivos: true)),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ProductosGrid(
                      productos: productosFiltrados,
                      onAdd: _onAddProducto,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            // Panel orden — ancho adaptativo
            SizedBox(
              width: orderPanelWidth,
              child: OrdenActualPanel(
                clienteController: _clienteController,
                onCheckout: () => _abrirCheckout(context),
              ),
            ),
          ],
        );
      },
    );
  }

// ---------------------------------------------------------------------------
  // Checkout: delega toda la lógica de venta al VentaBloc
  // ---------------------------------------------------------------------------

  Future<void> _abrirCheckout(BuildContext context) async {
    final carouselState = context.read<CarritoBloc>().state;
    if (carouselState is! CarritoLoaded || carouselState.items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('El carrito está vacío'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    developer.log('NuevaVentaPage: opening checkout - total=${carouselState.total}, items=${carouselState.items.length}', name: 'POS');

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => CheckoutDialog(
        total: carouselState.total,
        onComplete: (
          metodoPago,
          imprimirTicket,
          paidCents,
          changeCents,
          owner,
          ownerUseCostPrice,
          ownerPendingPayment,
        ) {
          developer.log('NuevaVentaPage: checkout complete - metodoPago=$metodoPago, imprimirTicket=$imprimirTicket, paidCents=$paidCents, changeCents=$changeCents', name: 'POS');
          _imprimirAlCompletar = imprimirTicket;
          Navigator.of(dialogContext).pop();
          context.read<VentaBloc>().add(
                ConfirmarVenta(
                  items: carouselState.items,
                  total: carouselState.total,
                  cliente: _clienteController.text.trim().isEmpty
                      ? null
                      : _clienteController.text.trim(),
                  origenStock: OrigenStock.almacen,
                  metodoPago: metodoPago,
                  owner: owner,
                  ownerUseCostPrice: ownerUseCostPrice,
                  ownerPendingPayment: ownerPendingPayment,
                  paidCents: paidCents,
                  changeCents: changeCents,
                ),
              );
        },
      ),
    );
  }

  Future<ResultadoCantidad?> _mostrarDialogCantidad({
    required BuildContext context,
    Producto? producto,
    required int cantidadInicial,
    int? stockMaximo,
    VentaDetalle? itemExistente,
  }) async {
    return showDialog<ResultadoCantidad>(
      context: context,
      builder: (ctx) => CantidadDialog(
        nombreProducto: producto?.nombre ?? itemExistente?.nombreProducto ?? 'Producto',
        cantidadInicial: cantidadInicial,
        stockMaximo: stockMaximo,
        producto: producto,
        itemExistente: itemExistente,
      ),
    );
  }

  int _calcularMaxPermitido(
    bool ventaPorCaja,
    int? stockMaximo,
    int? unidadesPorCaja,
  ) {
    if (stockMaximo == null || stockMaximo <= 0) return 0;
    if (ventaPorCaja && (unidadesPorCaja ?? 0) > 0) {
      return stockMaximo ~/ unidadesPorCaja!;
    }
    return stockMaximo;
  }
}
