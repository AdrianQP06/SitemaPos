import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/config/index.dart';
import '../../core/di/index.dart';
import '../../core/services/index.dart';
import '../../domain/entities/index.dart';
import '../bloc/dashboard/index.dart';
import '../bloc/sync/sync_bloc.dart';
import '../routing/index.dart';
import '../widgets/index.dart';

/// Página inicial con dashboard y diseño de cards.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DashboardBloc(
        getProductosUseCase: sl(),
        getVentasPorFechaUseCase: sl(),
      )..add(const LoadDashboard()),
      child: const _HomeView(),
    );
  }
}

class _HomeView extends StatefulWidget {
  const _HomeView();

  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView> {
  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
    );

    return BlocListener<SyncBloc, SyncState>(
      listenWhen: (_, s) =>
          s is SyncProductosPullados || s is SyncSuccess || s is SyncIdle,
      listener: (context, _) {
        // Cambios de sync/productos/ventas → refrescar métricas del dashboard
        context.read<DashboardBloc>().add(const LoadDashboard());
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: RepaintBoundary(
        child: Container(
          padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage('lib/core/assets/img/fondo.jpg'),
              fit: BoxFit.cover,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              _buildDashboardMetricas(context),
              Expanded(child: _buildGridContent(context)),
            ],
          ),
        ),
      ),
    ),
    );
  }

  Widget _buildDashboardMetricas(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.responsivePadding(context),
        vertical: AppSizes.gapSmall(context),
      ),
      child: BlocBuilder<DashboardBloc, DashboardState>(
        builder: (context, state) {
          if (state is DashboardLoading || state is DashboardInitial) {
            return SizedBox(
              height: 72,
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            );
          }
          if (state is! DashboardLoaded) return const SizedBox.shrink();

          return Row(
            children: [
              Expanded(
                child: _buildMetricaCard(
                  context,
                  titulo: 'Productos',
                  valor: '${state.totalProductos}',
                  icono: Icons.inventory_2_outlined,
                  color: Colors.blue,
                ),
              ),
              SizedBox(width: AppSizes.gapSmall(context)),
              Expanded(
                child: _buildMetricaCard(
                  context,
                  titulo: 'Stock bajo',
                  valor: '${state.productosStockBajo}',
                  icono: Icons.warning_amber_rounded,
                  color: state.productosStockBajo > 0
                      ? Colors.orange
                      : Colors.grey,
                  onTap: state.productosStockBajo > 0
                      ? () => _mostrarModalStockBajo(
                            context,
                            state.productosStockBajoLista,
                          )
                      : null,
                ),
              ),
              SizedBox(width: AppSizes.gapSmall(context)),
              Expanded(
                child: _buildMetricaCard(
                  context,
                  titulo: 'Total en caja',
                  valor: NumberFormat.currency(locale: 'es', symbol: '\$')
                      .format(state.ventasHoy),
                  icono: Icons.trending_up,
                  color: Colors.green,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _mostrarModalStockBajo(
      BuildContext context, List<Producto> productos) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _StockBajoModal(productos: productos),
    );
  }

  Widget _buildMetricaCard(
    BuildContext context, {
    required String titulo,
    required String valor,
    required IconData icono,
    required Color color,
    VoidCallback? onTap,
  }) {
    final card = Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: Colors.white.withValues(alpha: 0.95),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: EdgeInsets.all(AppSizes.gapSmall(context)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(icono, size: 20, color: color),
                  SizedBox(width: AppSizes.gapTiny(context)),
                  Expanded(
                    child: Text(
                      titulo,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (onTap != null)
                    Icon(Icons.chevron_right,
                        size: 16, color: Colors.grey.shade400),
                ],
              ),
              SizedBox(height: AppSizes.gapTiny(context)),
              Text(
                valor,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
    return card;
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: AppSizes.allPadding(context),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: _buildTitle(context)),
          IconButton(
            onPressed: _buscarImpresoraDesdeHeader,
            icon: const Icon(Icons.print),
            tooltip: 'Buscar impresora',
            color: Theme.of(context).colorScheme.primary,
          ),
        ],
      ),
    );
  }

  Widget _buildTitle(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'GRUPO LUNA',
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            fontSize: AppSizes.responsiveSize(
              context,
              small: AppSizes.fontSizeSmallTitle(context),
              medium: AppSizes.fontSizeMediumTitle(context),
              large: AppSizes.fontSizeLargeTitle(context),
              extraLarge: AppSizes.fontSizeExtraLargeTitle(context),
            ),
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
        SizedBox(height: AppSizes.gapTiny(context)),
        Text(
          'Sistema de Venta y Control',
          style: TextStyle(
            color: Colors.grey.shade800,
            fontSize: AppSizes.responsiveSize(
              context,
              small: AppSizes.fontSizeSmallText(context),
              medium: AppSizes.fontSizeMediumText(context),
              large: AppSizes.fontSizeLargeText(context),
              extraLarge: AppSizes.fontSizeExtraLargeText(context),
            ),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildGridContent(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: AppSizes.getCardMaxWidth(context) *
              AppSizes.orientationValue(context, portrait: 2.5, landscape: 3.5),
        ),
        child: Padding(
          padding: EdgeInsets.only(
            left: AppSizes.responsivePadding(context),
            right: AppSizes.responsivePadding(context),
            top: AppSizes.gapSmall(context),
          ),
          child: GridView.count(
            shrinkWrap: true,
            crossAxisCount: AppSizes.getGridColumns(
              context,
              portraitColumns: 2,
              landscapeColumns: 3,
            ),
            crossAxisSpacing: AppSizes.gapMedium(context),
            mainAxisSpacing: AppSizes.gapMedium(context),
            childAspectRatio: AppSizes.getAspectRatio(
              context,
              portrait: 1.30,
              landscape: 1.30,
            ),
            children: _buildCardsList(context),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildCardsList(BuildContext context) {
    return [
      _buildCard(
        context,
        title: 'INVENTARIO',
        description: 'Productos y stock',
        icon: Icons.inventory_2_outlined,
        onTap: () => context.pushNamed(AppRoutes.productos),
      ),
      _buildCard(
        context,
        title: 'Venta',
        description: 'Gestionar ventas',
        icon: Icons.sell_outlined,
        onTap: () async {
          await context.pushNamed(AppRoutes.ventas);
          if (!mounted) return;
          context.read<DashboardBloc>().add(const LoadDashboard());
        },
      ),
      _buildCard(
        context,
        title: 'Nueva venta',
        description: 'Registrar venta rápida',
        icon: Icons.point_of_sale_outlined,
        onTap: () async {
          await context.pushNamed(AppRoutes.nuevaVenta);
          if (!mounted) return;
          context.read<DashboardBloc>().add(const LoadDashboard());
        },
      ),
      _buildCard(
        context,
        title: 'Recibo',
        description: 'Configurar recibo térmico',
        icon: Icons.receipt_long_outlined,
        onTap: () => context.pushNamed(AppRoutes.impresoraConfig),
      ),
    ];
  }

  Widget _buildCard(
    BuildContext context, {
    required String title,
    required String description,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: AppSizes.circularBorderRadius(context),
      ),
      color: Colors.white,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppSizes.circularBorderRadius(context),
        child: Padding(
          padding: AppSizes.allPadding(context, AppSizes.gapSmall(context)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: Colors.black87,
                  fontSize: AppSizes.responsiveSize(
                    context,
                    small: AppSizes.fontSizeSmallText(context) * 0.9,
                    medium: AppSizes.fontSizeMediumText(context) * 0.9,
                    large: AppSizes.fontSizeLargeText(context) * 0.9,
                    extraLarge: AppSizes.fontSizeExtraLargeText(context) * 0.9,
                  ),
                  fontWeight: FontWeight.bold,
                ),
              ),
              Flexible(
                child: Icon(
                  icon,
                  size: AppSizes.responsiveSize(
                    context,
                    small: AppSizes.iconSmall(context) * 1.8,
                    medium: AppSizes.iconMedium(context) * 1.8,
                    large: AppSizes.iconLarge(context) * 2,
                    extraLarge: AppSizes.iconExtraLarge(context) * 2,
                  ),
                  color: primaryColor,
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: const Color.fromARGB(255, 119, 117, 117),
                        fontSize: AppSizes.responsiveSize(
                          context,
                          small: AppSizes.fontSizeSmallText(context) * 0.75,
                          medium: AppSizes.fontSizeMediumText(context) * 0.75,
                          large: AppSizes.fontSizeLargeText(context) * 0.75,
                          extraLarge: AppSizes.fontSizeExtraLargeText(context) * 0.75,
                        ),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward,
                    size: AppSizes.responsiveSize(
                      context,
                      small: AppSizes.iconSmall(context) * 0.8,
                      medium: AppSizes.iconMedium(context) * 0.8,
                      large: AppSizes.iconLarge(context) * 0.8,
                      extraLarge: AppSizes.iconExtraLarge(context) * 0.8,
                    ),
                    color: primaryColor,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _buscarImpresoraDesdeHeader() async {
    log('HomePage.header - _buscarImpresoraDesdeHeader() presionado');
    final impresoraService = sl<ImpresoraService>();

    try {
      log('HomePage.header - startScan()...');
      await impresoraService.startScan();
    } catch (e) {
      if (!mounted) return;
      log('HomePage.header - error en startScan(): $e', level: 1000);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al buscar impresoras: $e'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    try {
      if (!mounted) return;
      log('HomePage.header - showDialog()...');
      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => BuscarImpresorasDialog(
          impresoraService: impresoraService,
        ),
      );
    } finally {
      log('HomePage.header - stopScan() en finally');
      await impresoraService.stopScan();
    }
  }
}

// ---------------------------------------------------------------------------
// Modal de productos con stock bajo
// ---------------------------------------------------------------------------

class _StockBajoModal extends StatelessWidget {
  final List<Producto> productos;

  const _StockBajoModal({required this.productos});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxHeight = MediaQuery.of(context).size.height * 0.75;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Manejador visual
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 4),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Encabezado
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: [
                Icon(Icons.warning_amber_rounded,
                    color: Colors.orange.shade700, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Productos con stock bajo',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.orange.shade800,
                    ),
                  ),
                ),
                Text(
                  '${productos.length} producto${productos.length == 1 ? '' : 's'}',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Listado
          Flexible(
            child: ListView.separated(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: productos.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final p = productos[i];
                final sinStock = (p.stockActual ?? 0) <= 0;
                final stockColor =
                    sinStock ? Colors.red.shade700 : Colors.orange.shade700;

                return ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  leading: CircleAvatar(
                    backgroundColor: stockColor.withValues(alpha: 0.12),
                    child: Icon(
                      sinStock
                          ? Icons.remove_shopping_cart_outlined
                          : Icons.inventory_2_outlined,
                      color: stockColor,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    p.nombre,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    sinStock
                        ? 'Sin stock  ·  mínimo: ${p.stockMinimo ?? 0}'
                        : 'Stock: ${p.stockActual ?? 0}  ·  mínimo: ${p.stockMinimo ?? 0}',
                    style: TextStyle(color: stockColor, fontSize: 12),
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: stockColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${p.stockActual ?? 0}',
                      style: TextStyle(
                        color: stockColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          // Botón cerrar
          Padding(
            padding: EdgeInsets.fromLTRB(
                16, 8, 16, 16 + MediaQuery.of(context).padding.bottom),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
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
