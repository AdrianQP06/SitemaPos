# Grupo Luna - Sistema de Venta y Control de Almacén

Aplicación Android (APK) para el control de ventas y gestión de inventario de un almacén. **Funciona 100% offline** utilizando base de datos SQLite local.

## Características

- **Control de productos**: Alta, edición, eliminación y búsqueda de productos
- **Control de stock**: Seguimiento de inventario con alertas de stock bajo
- **Registro de ventas**: Punto de venta con carrito y descuento automático de stock
- **Historial de ventas**: Consulta y filtrado por fechas
- **Generación de documentos**: Reportes PDF de inventario, ventas y tickets

## Arquitectura

El proyecto sigue **Clean Architecture** con las siguientes capas:

```
lib/
├── core/                    # Código compartido
│   ├── database/           # SQLite - DatabaseHelper
│   ├── di/                 # Inyección de dependencias (GetIt)
│   └── services/           # Servicios (PDF)
├── data/                    # Capa de datos
│   ├── datasources/        # Fuentes de datos locales (SQLite)
│   ├── models/             # Modelos de datos
│   └── repositories/       # Implementaciones de repositorios
├── domain/                  # Capa de dominio
│   ├── entities/           # Entidades de negocio
│   ├── repositories/       # Contratos (interfaces)
│   └── usecases/           # Casos de uso
└── presentation/           # Capa de presentación
    ├── bloc/               # BLoC (estado)
    ├── pages/              # Pantallas
    └── widgets/            # Widgets reutilizables
```

## Tecnologías

| Librería | Uso |
|----------|-----|
| **flutter_bloc** | Gestión de estado (BLoC pattern) |
| **equatable** | Comparación de objetos |
| **sqflite** | Base de datos SQLite (offline) |
| **get_it** | Inyección de dependencias |
| **pdf** + **printing** | Generación e impresión de documentos |
| **path_provider** | Rutas del sistema de archivos |
| **intl** | Formato de fechas y moneda |
| **uuid** | Identificadores únicos |

## Estructura de la base de datos

- **productos**: id, codigo, nombre, descripcion, precio_venta, precio_costo, stock_actual, stock_minimo, unidad, categoria, activo
- **ventas**: id, numero_venta, fecha, total, subtotal, descuento, cliente, vendedor, estado, notas
- **venta_detalles**: id, venta_id, producto_id, cantidad, precio_unitario, subtotal, descuento
- **categorias**: id, nombre, descripcion

## Cómo ejecutar

El proyecto tiene **dos flavors** (dos apps distintas):

| Flavor | Uso | Comando |
|--------|-----|---------|
| **almacen** | Almacén central: gestiona productos, crea tiendas, exporta | `run_almacen.bat` o `flutter run --flavor almacen --dart-define=APP_FLAVOR=almacen` |
| **tienda** | Punto de venta: importa datos, vende, stock por tienda | `run_tienda.bat` o `flutter run --flavor tienda --dart-define=APP_FLAVOR=tienda` |

```bash
# Obtener dependencias
flutter pub get

# Ejecutar app Almacén (Windows)
run_almacen.bat

# Ejecutar app Tienda (Windows)
run_tienda.bat

# Generar APK Almacén
flutter build apk --flavor almacen --dart-define=APP_FLAVOR=almacen --release

# Generar APK Tienda
flutter build apk --flavor tienda --dart-define=APP_FLAVOR=tienda --release
```

Las APK se generan en: `build/app/outputs/flutter-apk/`
- `app-almacen-release.apk` — App Almacén
- `app-tienda-release.apk` — App Tienda

**iOS:** Los flavors están configurados para Android. Para iOS, usa `flutter run -d ios --dart-define=APP_FLAVOR=almacen` o `--dart-define=APP_FLAVOR=tienda`. Para dos apps separadas en iOS se requieren schemes adicionales en Xcode.

## Documentos generados

Los PDF se guardan en la carpeta de documentos de la aplicación:
- **Reporte de inventario**: Lista de productos con stock actual y estado
- **Reporte de ventas**: Ventas por período con totales
- **Ticket de venta**: Comprobante detallado por venta

## Requisitos

- Flutter 3.9+
- Android SDK (para generar APK)
- Sin conexión a internet requerida
