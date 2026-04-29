import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/config/index.dart';
import '../../core/di/index.dart';
import '../../core/utils/display_text.dart';
import '../../domain/entities/index.dart';
import '../../domain/repositories/index.dart';
import '../bloc/producto/index.dart';
import '../bloc/sync/sync_bloc.dart';
import '../widgets/index.dart';

/// Página completa de Inventario (incluye PageLayout y BlocProvider).
class ProductosPage extends StatefulWidget {
  const ProductosPage({super.key});

  @override
  State<ProductosPage> createState() => _ProductosPageState();
}

class _ProductosPageState extends State<ProductosPage> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  final _listStorageKey = const PageStorageKey<String>('productos_list');
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    // Disparar pull del servidor al entrar a la página
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<SyncBloc>().add(const PullProductosServidor());
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ProductoBloc(
        getProductosUseCase: sl(),
        getProductosPorUbicacionUseCase: sl(),
        searchProductosUseCase: sl(),
        searchProductosPorUbicacionUseCase: sl(),
        crearProductoUseCase: sl(),
        actualizarProductoUseCase: sl(),
        eliminarProductoUseCase: sl(),
        eliminarProductoDeTiendaUseCase: sl(),
      )..add(const LoadProductos()),
      child: Builder(
        builder: (ctx) {
          final bloc = ctx.read<ProductoBloc>();
          return BlocListener<SyncBloc, SyncState>(
            listenWhen: (_, s) => s is SyncProductosPullados,
            listener: (_, __) {
              // Nuevos productos del servidor → recargar inventario local
              bloc.add(const RefreshProductos());
            },
            child: PageLayout(
              title: 'Inventario',
              actions: [
                ProductosPageActions(bloc: bloc),
              ],
              headerBottom: _buildSearchBar(ctx, bloc),
              child: _ProductosView(
                scrollController: _scrollController,
                listStorageKey: _listStorageKey,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context, ProductoBloc bloc) {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: 'Buscar producto...',
        prefixIcon: const Icon(Icons.search),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSizes.gapMedium(context),
          vertical: AppSizes.gapSmall(context),
        ),
      ),
      onChanged: (v) {
        _searchDebounce?.cancel();
        _searchDebounce = Timer(const Duration(milliseconds: 350), () {
          if (!mounted) return;
          final query = v.trim();
          if (query.isEmpty) {
            bloc.add(const LoadProductos());
          } else {
            bloc.add(SearchProductos(query));
          }
        });
      },
    );
  }
}

/// Iconos de acción para el header de Inventario.
class ProductosPageActions extends StatelessWidget {
  final ProductoBloc bloc;

  const ProductosPageActions({super.key, required this.bloc});

  @override
  Widget build(BuildContext context) {
    final iconSize = AppSizes.responsiveSize(
      context,
      small: 20.0,
      medium: AppSizes.iconMedium(context),
      large: AppSizes.iconLarge(context),
      extraLarge: AppSizes.iconExtraLarge(context),
    );
    const iconColor = AppColors.headerIcon;
    final compactStyle = IconButton.styleFrom(
      padding: const EdgeInsets.all(4),
      minimumSize: const Size(32, 32),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

    return IconButton(
      style: compactStyle,
      onPressed: () => _agregarProducto(context),
      icon: Icon(Icons.add_circle_outline, size: iconSize, color: iconColor),
      tooltip: 'Agregar producto',
    );
  }

  Future<void> _agregarProducto(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => ProductoFormDialog(
        onSave: (p) {
          Navigator.pop(ctx);
          bloc.add(AddProducto(p));
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Producto "${p.nombre}" creado')),
            );
          }
        },
      ),
    );
  }

}

class _ProductosView extends StatelessWidget {
  final ScrollController scrollController;
  final PageStorageKey<String> listStorageKey;

  const _ProductosView({
    required this.scrollController,
    required this.listStorageKey,
  });

  @override
  Widget build(BuildContext context) {
    return BlocListener<ProductoBloc, ProductoState>(
      listenWhen: (prev, curr) => curr is ProductoError,
      listener: (context, state) {
        if (state is ProductoError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message), backgroundColor: AppColors.error),
          );
        }
      },
      child: Padding(
        padding: EdgeInsets.only(
          left: AppSizes.responsivePadding(context),
          right: AppSizes.responsivePadding(context),
          bottom: AppSizes.responsivePadding(context),
          top: AppSizes.gapTiny(context),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _buildContent(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    return BlocBuilder<ProductoBloc, ProductoState>(
      builder: (context, state) {
        if (state is ProductoLoaded) {
          final productos = [...state.productos]
            ..sort(
              (a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()),
            );
          if (productos.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 64,
                    color: AppColors.iconMuted,
                  ),
                  SizedBox(height: AppSizes.gapMedium(context)),
                  Text(
                    'No hay productos',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                  SizedBox(height: AppSizes.gapSmall(context)),
                  Text(
                    'Usa el botón + para agregar',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.iconMuted,
                        ),
                  ),
                ],
              ),
            );
          }
          return Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ListHeader(productCount: productos.length),
                  Expanded(
                    child: ListView.builder(
                      key: listStorageKey,
                      controller: scrollController,
                      padding: EdgeInsets.symmetric(
                        horizontal: AppSizes.gapSmall(context),
                        vertical: AppSizes.gapTiny(context),
                      ),
                      itemCount: productos.length,
                      itemBuilder: (context, i) => KeyedSubtree(
                        key: ValueKey(productos[i].id),
                        child: _ProductoCard(producto: productos[i]),
                      ),
                    ),
                  ),
                ],
              ),
              if (state.isRefreshing)
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: LinearProgressIndicator(minHeight: 2),
                ),
            ],
          );
        }
        if (state is ProductoLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        return const SizedBox.shrink();
      },
    );
  }
}

class _ListHeader extends StatelessWidget {
  final int productCount;

  const _ListHeader({required this.productCount});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.gapMedium(context),
        vertical: AppSizes.gapTiny(context),
      ),
      decoration: BoxDecoration(
        color: AppColors.backgroundSecondary,
        border: Border(
          bottom: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      child: Row(
        children: [
          Text(
            '$productCount producto${productCount == 1 ? '' : 's'}',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
          ),
        ],
      ),
    );
  }
}

/// Estado visual del stock según umbrales (0 = rojo, ≤15% bajo mínimo = warning, >15% sobre mínimo = verde).
Color? _colorStock(int? stock, int? stockMinimo) {
  final s = stock ?? 0;
  final min = stockMinimo ?? 1;
  if (s == 0) return AppColors.error;
  if (min <= 0) return s > 0 ? AppColors.success : AppColors.error;
  final umbralBajo = (min * 0.85).ceil();
  final umbralAlto = (min * 1.15).ceil();
  if (s <= umbralBajo) return AppColors.warning;
  if (s >= umbralAlto) return AppColors.success;
  return null; // neutro entre umbrales
}

class _MetricChip extends StatelessWidget {
  final String label;
  final int? value;
  final Color? color;

  const _MetricChip({
    required this.label,
    required this.value,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      '$label: ${value ?? '-'}',
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontSize: 11,
            color: color ?? AppColors.textSecondary,
            fontWeight: color != null ? FontWeight.w600 : FontWeight.w500,
          ),
    );
  }
}

class _ProductoCard extends StatelessWidget {
  final Producto producto;

  const _ProductoCard({required this.producto});

  @override
  Widget build(BuildContext context) {
    final p = producto;
    final codigoUi = productCodeForDisplay(p.codigo);
    final tieneStockMinimo = p.stockMinimo != null && p.stockMinimo! > 0;

    return Card(
      margin: EdgeInsets.only(bottom: AppSizes.gapSmall(context)),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      child: InkWell(
        onTap: () => _editarProducto(context),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppSizes.gapSmall(context),
            vertical: AppSizes.gapTiny(context) * 2,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            p.nombre,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (p.tieneStockBajo)
                          Container(
                            margin: const EdgeInsets.only(left: 4),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.stockBajoBackground,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Bajo',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.stockBajoText,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (codigoUi != null) ...[
                      SizedBox(height: AppSizes.gapTiny(context)),
                      Text(
                        codigoUi,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                            ),
                      ),
                    ],
                    SizedBox(height: AppSizes.gapTiny(context)),
                    Wrap(
                      spacing: AppSizes.gapSmall(context),
                      runSpacing: AppSizes.gapTiny(context),
                      children: [
                        _MetricChip(label: 'Inicio', value: p.inicio),
                        _MetricChip(label: 'Entrada', value: p.entrada),
                        _MetricChip(label: 'Venta', value: p.venta),
                        if (tieneStockMinimo)
                          _MetricChip(label: 'Stock Mín', value: p.stockMinimo),
                        _MetricChip(
                          label: 'Stock Actual',
                          value: p.stockActual,
                          color: _colorStock(p.stockActual, p.stockMinimo),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _editarProducto(context),
                icon: const Icon(Icons.edit_outlined, size: 18),
                style: IconButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.all(4),
                  minimumSize: const Size(32, 32),
                ),
                tooltip: 'Editar',
              ),
              IconButton(
                onPressed: () => _confirmarEliminar(context),
                icon: const Icon(Icons.delete_outline, size: 18),
                style: IconButton.styleFrom(
                  foregroundColor: AppColors.delete,
                  padding: const EdgeInsets.all(4),
                  minimumSize: const Size(32, 32),
                ),
                tooltip: 'Eliminar',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editarProducto(BuildContext context) async {
    final desdeBd = await sl<ProductoRepository>().obtenerPorId(producto.id);
    if (!context.mounted) return;
    final paraFormulario = desdeBd ?? producto;
    await showDialog<void>(
      context: context,
      builder: (ctx) => ProductoFormDialog(
        producto: paraFormulario,
        onSave: (p) {
          Navigator.pop(ctx);
          context.read<ProductoBloc>().add(UpdateProducto(p));
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Producto "${p.nombre}" actualizado')),
            );
          }
        },
      ),
    );
  }

  Future<void> _confirmarEliminar(BuildContext context) async {
    final viewInsets = MediaQuery.of(context).viewInsets;
    final bottomPadding = viewInsets.bottom > 0 ? viewInsets.bottom + 8 : 16.0;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar producto'),
        contentPadding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 16,
          bottom: bottomPadding,
        ),
        content: SingleChildScrollView(
          child: Text(
            '¿Eliminar "${producto.nombre}"? Esta acción no se puede deshacer.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      context.read<ProductoBloc>().add(DeleteProducto(producto.id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Producto "${producto.nombre}" eliminado')),
      );
    }
  }
}

