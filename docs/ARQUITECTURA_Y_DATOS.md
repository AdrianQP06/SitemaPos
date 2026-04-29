# Documentación Técnica - Sistema de Venta y Control

## 1. Arquitectura del Sistema

### 1.1 Clean Architecture

El proyecto implementa Clean Architecture con tres capas principales:

#### Capa de Dominio (domain/)
- **Entidades**: Objetos de negocio puros (Producto, Venta, VentaDetalle, Categoria)
- **Repositorios**: Interfaces/contratos que definen las operaciones de datos
- **Casos de uso**: Lógica de negocio aislada (GetProductos, CrearVenta, etc.)

#### Capa de Datos (data/)
- **DataSources**: Implementación con SQLite (ProductoLocalDataSource, VentaLocalDataSource)
- **Models**: Modelos con mapeo JSON y herencia de entidades
- **Repositories**: Implementaciones concretas de los contratos del dominio

#### Capa de Presentación (presentation/)
- **BLoC**: Gestión de estado (ProductoBloc, VentaBloc, CarritoBloc)
- **Pages**: Pantallas de la aplicación
- **Widgets**: Componentes reutilizables

### 1.2 Flujo de datos

```
UI (Widget) → BLoC (Event) → UseCase → Repository → DataSource → SQLite
                ↑                                              ↓
                └──────── BLoC (State) ←────────────────────────┘
```

---

## 2. Datos Requeridos y Modelos

### 2.1 Producto

| Campo | Tipo | Requerido | Descripción |
|-------|------|-----------|-------------|
| id | String (UUID) | Sí | Identificador único |
| codigo | String | Sí | Código de barras o SKU |
| nombre | String | Sí | Nombre del producto |
| descripcion | String | No | Descripción detallada |
| precio_venta | double | Sí | Precio de venta al público |
| precio_costo | double | No | Costo de adquisición |
| stock_actual | int | Sí | Cantidad en inventario |
| stock_minimo | int | No | Alerta de stock bajo (default: 0) |
| unidad | String | No | UND, KG, L, etc. (default: UND) |
| categoria | String | No | Categoría del producto |
| activo | bool | No | Si está disponible (default: true) |

### 2.2 Venta

| Campo | Tipo | Requerido | Descripción |
|-------|------|-----------|-------------|
| id | String (UUID) | Sí | Identificador único |
| numero_venta | String | Sí | Número secuencial (VTA-000001) |
| fecha | DateTime | Sí | Fecha y hora de la venta |
| total | double | Sí | Monto total |
| subtotal | double | Sí | Suma de items antes de descuentos |
| descuento | double | No | Descuento aplicado (default: 0) |
| cliente | String | No | Nombre del cliente |
| vendedor | String | No | Nombre del vendedor |
| estado | String | No | completada, anulada, etc. |
| notas | String | No | Observaciones |

### 2.3 VentaDetalle (ítem de venta)

| Campo | Tipo | Requerido | Descripción |
|-------|------|-----------|-------------|
| id | String | Sí | Identificador único |
| venta_id | String | Sí | ID de la venta padre |
| producto_id | String | Sí | ID del producto |
| cantidad | int | Sí | Cantidad vendida |
| precio_unitario | double | Sí | Precio al momento de la venta |
| subtotal | double | Sí | cantidad × precio_unitario |
| descuento | double | No | Descuento del ítem |

### 2.4 Categoría

| Campo | Tipo | Requerido | Descripción |
|-------|------|-----------|-------------|
| id | String (UUID) | Sí | Identificador único |
| nombre | String | Sí | Nombre de la categoría |
| descripcion | String | No | Descripción |

---

## 3. Documentos PDF Generados

### 3.1 Reporte de Inventario

**Contenido:**
- Encabezado: "Reporte de Inventario" + fecha de generación
- Tabla: Código, Producto, Stock, Mínimo, Precio, Estado (OK/BAJO)
- Resumen: Total productos, productos con stock bajo

### 3.2 Reporte de Ventas

**Contenido:**
- Encabezado: "Reporte de Ventas" + período + fecha de generación
- Tabla: Nº Venta, Fecha, Cliente, Total
- Resumen: Cantidad de ventas, monto total

### 3.3 Ticket de Venta

**Contenido:**
- Encabezado: "GRUPO LUNA"
- Número de venta, fecha, cliente
- Detalle de productos (nombre × cantidad = subtotal)
- Subtotal, descuento (si aplica), total
- Pie: "¡Gracias por su compra!"

---

## 4. Funcionamiento Offline

- **Base de datos**: SQLite almacenada localmente en el dispositivo
- **Sin dependencias de red**: No se requieren APIs ni conexión a internet
- **Persistencia**: Todos los datos se guardan en el dispositivo
- **Sincronización**: No implementada (app 100% offline por diseño)

---

## 5. Dependencias Principales

```
flutter_bloc: ^8.1.6    # Estado
equatable: ^2.0.5       # Igualdad
sqflite: ^2.3.2         # SQLite
get_it: ^7.6.7          # DI
pdf: ^3.10.7            # PDF
printing: ^5.12.0       # Impresión
path_provider: ^2.1.2   # Rutas
intl: ^0.19.0           # Formato
uuid: ^4.3.3            # UUIDs
```

---

## 6. Generación de la APK

```bash
flutter build apk --release
```

Salida: `build/app/outputs/flutter-apk/app-release.apk`
