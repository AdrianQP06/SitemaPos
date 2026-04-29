import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/config/index.dart';
import 'core/di/index.dart';
import 'presentation/bloc/sync/sync_bloc.dart';
import 'presentation/routing/index.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Intenta ocultar la barra inferior (modo inmersivo "sticky").
  // En algunos dispositivos con navegación por gestos, el usuario puede
  // volver a mostrarla con un swipe, pero la app volverá a ocultarla.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  await init();
  runApp(const AlmacenApp());
}

class _AlmacenAppWrapper extends StatelessWidget {
  const _AlmacenAppWrapper();

  @override
  Widget build(BuildContext context) {
    final GoRouter appRouter = createAppRouter();
    return MaterialApp.router(
      title: 'Grupo Luna - Sistema de Venta y Control',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      themeMode: ThemeMode.light,
      routerConfig: appRouter,
    );
  }
}

class AlmacenApp extends StatelessWidget {
  const AlmacenApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SyncBloc>(
      create: (_) => sl<SyncBloc>(),
      child: const _AlmacenAppWrapper(),
    );
  }
}
