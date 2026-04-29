import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../pages/index.dart';
import '../widgets/index.dart';

class AppRoutes {
  static const bootstrap = 'bootstrap';
  static const home = 'home';
  static const configuracion = 'configuracion';
  static const productos = 'productos';
  static const ventas = 'ventas';
  static const nuevaVenta = 'nuevaVenta';
  static const impresoraConfig = 'impresoraConfig';
}

GoRouter createAppRouter() {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        name: AppRoutes.bootstrap,
        builder: (_, __) => const _BootstrapPage(),
      ),
      GoRoute(
        path: '/home',
        name: AppRoutes.home,
        builder: (_, __) => const HomePage(),
      ),
      GoRoute(
        path: '/configuracion',
        name: AppRoutes.configuracion,
        builder: (_, __) => const ConfiguracionPage(),
      ),
      GoRoute(
        path: '/productos',
        name: AppRoutes.productos,
        builder: (_, __) => const ProductosPage(),
      ),
      GoRoute(
        path: '/ventas',
        name: AppRoutes.ventas,
        builder: (_, __) => const PageLayout(
          title: 'Ventas',
          child: VentasPage(),
        ),
      ),
      GoRoute(
        path: '/nueva-venta',
        name: AppRoutes.nuevaVenta,
        builder: (_, __) => const PageLayout(
          title: 'Nueva venta',
          child: NuevaVentaPage(),
        ),
      ),
      GoRoute(
        path: '/impresora',
        name: AppRoutes.impresoraConfig,
        builder: (_, __) => const ImpresoraConfigPage(),
      ),
    ],
  );
}

class _BootstrapPage extends StatelessWidget {
  const _BootstrapPage();

  @override
  Widget build(BuildContext context) {
    return const HomePage();
  }
}
