import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/index.dart';
import '../../core/di/index.dart';
import '../../core/services/index.dart';
import '../bloc/tienda/index.dart';
import '../routing/index.dart';

/// Pantalla de configuración de ubicación (tienda activa).
class ConfiguracionPage extends StatelessWidget {
  const ConfiguracionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => TiendaBloc(
        getTiendasUseCase: sl(),
        crearTiendaUseCase: sl(),
        eliminarTiendaUseCase: sl(),
      )..add(const LoadTiendas()),
      child: const _ConfiguracionView(),
    );
  }
}

class _ConfiguracionView extends StatefulWidget {
  const _ConfiguracionView();

  @override
  State<_ConfiguracionView> createState() => _ConfiguracionViewState();
}

class _ConfiguracionViewState extends State<_ConfiguracionView> {
  final _ubicacionService = UbicacionService();
  String? _tiendaIdSeleccionada;
  bool _guardando = false;

  Future<void> _guardar() async {
    final tiendaBloc = context.read<TiendaBloc>();
    final tiendaState = tiendaBloc.state;
    if (tiendaState is! TiendaLoaded || _tiendaIdSeleccionada == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecciona una tienda'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final tienda = tiendaState.tiendas.firstWhere(
      (t) => t.id == _tiendaIdSeleccionada,
      orElse: () => tiendaState.tiendas.first,
    );

    setState(() => _guardando = true);
    try {
      await _ubicacionService.guardarTienda(
        tiendaId: tienda.id,
        nombreTienda: tienda.nombre,
      );
      if (!mounted) return;
      context.goNamed(AppRoutes.home);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
        );
        setState(() => _guardando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
    );

    return Scaffold(
      body: Container(
        padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('lib/core/assets/img/fondo.jpg'),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: AppSizes.allPadding(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Configuración de tienda',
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
                  ),
                ),
                SizedBox(height: AppSizes.gapSmall(context)),
                Text(
                  'Selecciona la tienda u oficina de este dispositivo.',
                  style: TextStyle(
                    color: Colors.grey.shade800,
                    fontSize: AppSizes.fontSizeMediumText(context),
                  ),
                ),
                SizedBox(height: AppSizes.gapMedium(context)),
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: AppSizes.circularBorderRadius(context),
                  ),
                  child: Padding(
                    padding: AppSizes.allPadding(context, AppSizes.gapSmall(context)),
                    child: BlocBuilder<TiendaBloc, TiendaState>(
                      builder: (context, state) {
                        if (state is TiendaLoading) {
                          return const Padding(
                            padding: EdgeInsets.all(24),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        if (state is TiendaError) {
                          return Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              'Error: ${state.message}',
                              style: const TextStyle(color: AppColors.error),
                            ),
                          );
                        }
                        if (state is TiendaLoaded && state.tiendas.isEmpty) {
                          return Padding(
                            padding: AppSizes.allPadding(context, AppSizes.gapSmall(context)),
                            child: Text(
                              'No hay tiendas disponibles. Crea una tienda desde Inventario.',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: AppSizes.fontSizeSmallText(context),
                              ),
                            ),
                          );
                        }
                        if (state is TiendaLoaded) {
                          _tiendaIdSeleccionada ??= state.tiendas.first.id;
                          return DropdownButtonFormField<String>(
                            initialValue: _tiendaIdSeleccionada,
                            decoration: const InputDecoration(
                              labelText: 'Tienda',
                              border: OutlineInputBorder(),
                            ),
                            items: state.tiendas
                                .map((t) => DropdownMenuItem(
                                      value: t.id,
                                      child: Text(t.nombre),
                                    ))
                                .toList(),
                            onChanged: (v) => setState(() => _tiendaIdSeleccionada = v),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                ),
                const Spacer(),
                BlocBuilder<TiendaBloc, TiendaState>(
                  builder: (context, state) {
                    final hayTiendas = state is TiendaLoaded && state.tiendas.isNotEmpty;
                    return SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: (_guardando || !hayTiendas) ? null : _guardar,
                        child: _guardando
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Continuar'),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
