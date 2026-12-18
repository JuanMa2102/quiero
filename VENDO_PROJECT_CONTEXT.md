# Vendo. — Contexto del proyecto

> Cada venta cuenta. | Producto de Eben Tec

**Tipo de documento:** especificación inicial y guía de desarrollo incremental para asistentes de programación (vibe coding). No es una orden para implementar todo el sistema. Las decisiones marcadas como propuestas pueden ajustarse antes de implementar el módulo correspondiente.

## 1. Visión del producto

Vendo es una aplicación móvil de punto de venta e inventario para pequeñas tiendas. Sustituye el registro manual de ventas y existencias en libretas. Su principal objetivo es registrar una venta rápidamente, con o sin código de barras, y mantener un inventario confiable.

El caso inicial es una tienda familiar que vende abarrotes y productos como maíz por bulto, frijol y otros artículos sin código comercial. Los operadores no necesariamente tienen experiencia con sistemas informáticos.

### Principios

- Mobile first: uso principal desde un teléfono Android; iOS como posibilidad futura.
- Offline first con sincronización compartida: las funciones esenciales (ventas, catálogo en caché, movimientos locales) operan sin conexión mediante SQLite local y se sincronizan con el backend compartido cuando vuelve internet.
- Simplicidad: minimizar pulsaciones, escritura y navegación en las operaciones frecuentes.
- Integridad: nunca perder o alterar silenciosamente el historial de ventas e inventario.
- Multi-tenant y multi-tienda: datos aislados por empresa (`company_id`) y por tienda (`store_id`); un usuario puede operar en varias tiendas asignadas.
- Escalabilidad gradual: separar reglas de negocio, persistencia local, sincronización e interfaz.

**Alcance actualizado:** almacenamiento compartido entre usuarios/dispositivos vía FastAPI con migraciones versionadas (Alembic), inicio de sesión con usuario y contraseña, aislamiento por empresa (multi-tenant), múltiples tiendas con catálogo independiente por tienda, y registro mediante creación de empresa o liga de invitación.

## 2. Alcance funcional del MVP

### 2.1 Productos y categorías

- Crear, editar, consultar, buscar y desactivar productos.
- Campos: nombre, SKU interno único, código de barras opcional y único si existe, categoría, precio de venta, costo opcional, unidad de venta y umbral de stock bajo opcional.
- Registrar productos con cámara o introducir códigos manualmente; no consultar catálogos de terceros como requisito.
- Permitir productos sin código de barras, por ejemplo `MZ-100` para un bulto de maíz.
- Buscar por nombre, SKU o código de barras, ignorando mayúsculas/minúsculas cuando corresponda.
- Si un producto ya tiene historial, desactivarlo en lugar de eliminarlo físicamente.

### 2.2 Almacén

- Listado de existencias con búsqueda, categorías y filtro de stock bajo.
- Entradas de mercancía, ajustes justificados y consulta del historial de movimientos.
- El stock inicial también se registra como movimiento de entrada.
- Visualizar cantidad y unidad de venta (pieza, bulto, kg, etc.).
- El inventario no debe editarse de forma directa sin generar un movimiento trazable.

### 2.3 Ventas

- La pantalla inicial operativa es Nueva venta.
- Añadir artículos mediante escaneo de cámara, búsqueda por nombre o SKU, o escritura de código comercial.
- Aumentar, disminuir y quitar cantidades del carrito.
- Mostrar precio unitario, subtotal por artículo y total actualizado.
- Agregar una nota general opcional (por ejemplo, nombre del comprador u observación).
- Confirmar la venta de forma explícita y descontar el inventario.
- Mostrar confirmación clara; preparar un nuevo carrito únicamente cuando se haya guardado correctamente.
- Si se escanea un código desconocido, permitir abrir el registro de un producto sin perder el carrito.
- Los precios se toman del catálogo al añadir el producto y se guardan como una instantánea histórica al confirmar.

### 2.4 Historial y cancelación

- Listar ventas por fecha, folio y estado (completada o cancelada).
- Consultar el detalle: artículos, cantidades, precios, importe y notas.
- Permitir agregar notas posteriores con fecha, sin alterar los importes de la venta.
- Cancelación total con confirmación y motivo obligatorio.
- Una cancelación válida conserva la venta y genera movimientos inversos de inventario.
- Las devoluciones parciales y cambios de productos después del cobro quedan fuera del MVP.

### 2.5 Resumen básico

- Total de ventas vigentes del día, número de ventas completadas y canceladas.
- Productos con stock bajo.
- Si existe información de costos suficiente, mostrar utilidad bruta estimada; nunca tratar costo desconocido como cero.
- Excluir ventas canceladas de los ingresos netos y mostrar cancelaciones por separado.

### 2.6 Respaldo y restauración

- Exportar un respaldo consistente de los datos a una ubicación elegida por el usuario, fuera del almacenamiento privado de la aplicación.
- Restaurar con confirmación, validación de formato y versión de esquema; no sobrescribir los datos si el archivo es inválido.
- Antes de reemplazar la base, crear un respaldo de seguridad de los datos actuales.
- Mostrar fecha del último respaldo exportado; explicar que guardar únicamente en el mismo dispositivo no protege contra su pérdida.
- El formato exacto de respaldo se definirá al implementar este módulo. No copiar una base SQLite activa sin considerar sus archivos WAL y la consistencia de la instantánea.

## 3. Stack técnico

| Componente | Elección |
| --- | --- |
| Plataforma móvil | Flutter / Dart, Android como objetivo inicial (`mobile/`) |
| Persistencia local (offline) | SQLite mediante Drift + cola de sincronización (`outbox`) |
| Estado | Riverpod |
| Navegación | GoRouter |
| Escáner | mobile_scanner |
| UI | Material 3 personalizado |
| Tipografía | Inter, incluida localmente como assets |
| Formato de moneda | MXN, es-MX |
| Backend compartido | FastAPI (Python 3.12+), SQLAlchemy 2, migraciones con Alembic (`backend/`) |
| Base de datos remota | PostgreSQL en producción (SQLite compatible en desarrollo/pruebas) |
| Autenticación | Usuario y contraseña (Argon2/bcrypt), JWT (access + refresh rotatorio) y sesión offline cacheada |

Utilizar versiones estables y compatibles al iniciar el repositorio; fijar dependencias resueltas y conservar `pubspec.lock`. No agregar dependencias sin justificación. En Android, usar el modelo de reconocimiento de códigos incluido en la aplicación (bundled ML Kit) para no depender de una descarga inicial. Verificarlo en modo avión con una instalación nueva.

## 4. Arquitectura

Arquitectura modular por funcionalidades (feature-first). Mantener las reglas de negocio fuera de widgets. Evitar una arquitectura hexagonal excesivamente ceremonial; usar interfaces cuando exista un límite útil entre dominio y almacenamiento.

```text
vendo/
├── VENDO_PROJECT_CONTEXT.md   # Este documento
├── backend/                   # API FastAPI + migraciones Alembic + tests
│   ├── alembic/
│   ├── app/
│   │   ├── api/               # Rutas: auth, company/stores, invitations, sync
│   │   ├── core/              # Config, seguridad, rate limiting, headers
│   │   ├── db/                # Base y sesiones SQLAlchemy
│   │   ├── models/            # Modelos ORM (tenant, auth, pos, sync)
│   │   └── schemas/           # Esquemas Pydantic
│   └── tests/
└── mobile/                    # App Flutter offline-first (feature-first)
    ├── assets/
    │   └── fonts/
    ├── lib/
    │   ├── main.dart
    │   ├── app/
    │   │   ├── app.dart
    │   │   ├── router/
    │   │   └── theme/
    │   ├── core/
    │   │   ├── database/      # Drift + outbox de sincronización
    │   │   ├── errors/
    │   │   ├── network/       # Cliente HTTP + sesión autenticada
    │   │   └── utils/
    │   ├── features/
    │   │   ├── auth/          # Login, registro (empresa o invitación), selector de tienda
    │   │   ├── products/
    │   │   ├── inventory/
    │   │   ├── sales/
    │   │   ├── dashboard/
    │   │   └── backup/
    │   └── shared/
    │       └── widgets/
    └── test/
```

Cada feature puede contener `domain/`, `data/` y `presentation/` cuando sea necesario. No crear capas o carpetas vacías solo por cumplir el esquema.

- Presentation: pantallas, componentes y providers/controladores de UI.
- Domain: entidades, validaciones y casos de uso de negocio.
- Data: tablas, DAOs, implementación de repositorios y mapeadores.
- Core database: conexión, esquema, migraciones y transacciones compartidas.
- Fuente de verdad: SQLite, no el estado temporal de la interfaz.

## 5. Modelo de datos conceptual

La siguiente estructura es una base de diseño, no SQL definitivo. Usar claves foráneas, restricciones de unicidad, índices de búsqueda y migraciones versionadas.

| Tabla | Campos principales |
| --- | --- |
| `companies` | id, name, slug, is_active, created_at, updated_at |
| `stores` | id, company_id, name, code, address (nullable), is_active, created_at, updated_at |
| `users` | id, username, email (nullable), full_name, password_hash, is_active, token_version, created_at, updated_at |
| `company_memberships` | id, company_id, user_id, role (`owner`, `admin`, `staff`), is_active, created_at |
| `store_memberships` | id, company_id, store_id, user_id, role (`manager`, `cashier`), is_active, created_at |
| `invitations` | id, company_id, created_by_user_id, token_hash, role, store_ids, max_uses, uses_count, expires_at, revoked_at, created_at |
| `refresh_sessions` | id, user_id, token_hash, device_id (nullable), expires_at, revoked_at, created_at |
| `categories` | id, company_id, store_id, name, version, created_at, updated_at, deleted_at (nullable) |
| `products` | id, company_id, store_id, category_id (nullable), name, sku, barcode (nullable), unit, quantity_scale, sale_price_cents, cost_price_cents (nullable), stock_qty, min_stock_qty (nullable), needs_stock_review, is_active, version, created_at, updated_at |
| `sales` | id, company_id, store_id, created_by_user_id, folio, status, total_cents, notes (nullable), cancellation_reason (nullable), operation_id, created_at, cancelled_at (nullable), synced_at (nullable) |
| `sale_items` | id, company_id, store_id, sale_id, product_id, product_name_snapshot, sku_snapshot, unit_snapshot, quantity, quantity_scale, unit_price_cents, unit_cost_cents (nullable), subtotal_cents |
| `stock_movements` | id, company_id, store_id, created_by_user_id, product_id, sale_id (nullable), sale_item_id (nullable), type, quantity_delta, reason (nullable), operation_id, created_at |
| `sale_notes` | id, company_id, store_id, created_by_user_id, sale_id, content, created_at |
| `sync_operations` | id, company_id, store_id, user_id, operation_id, entity_type, status, processed_at |

`UUID` para identificadores de entidades. Folio local, único y legible para las ventas. Guardar fechas en UTC y convertir a la zona local del dispositivo para visualización y reportes. Los códigos de barras se almacenan como texto para no perder ceros iniciales. Los SKU se normalizan a mayúsculas y sin espacios externos; el código de barras se conserva como texto, eliminando solo espacios externos. Evitar que un SKU y el código de barras de otro producto sean idénticos y ambiguos.

### Dinero y cantidades

- Guardar dinero en centavos enteros; no usar `double` para cálculos financieros.
- Propuesta: cantidades enteras escaladas por unidad. Pieza/bulto: escala 1; kg: escala 1000 (1250 representa 1.250 kg). No mezclar unidades del mismo producto sin conversión explícita; un bulto y un kg pueden ser productos diferentes en el MVP.
- Subtotal = precio por unidad × cantidad / escala, redondeado a centavos mediante una política única (propuesta: redondeo aritmético half-up por línea). Total = suma de subtotales.
- No cambiar la unidad o escala de un producto con movimientos históricos sin un proceso de conversión diseñado y validado.

### Estados y movimientos

- Venta: `completed`, `cancelled`. Carrito en edición no es una venta confirmada.
- Inventario: `initial_stock`, `purchase`, `adjustment`, `sale`, `sale_cancellation`.
- `quantity_delta` con signo: entrada positiva, salida negativa.
- Mantener `products.stock_qty` como saldo materializado y actualizado atómicamente junto con el registro de movimientos. Debe coincidir con la suma de sus movimientos.

## 6. Reglas de negocio y consistencia

1. Una venta requiere al menos un producto activo, cantidades positivas y precios válidos.
2. En el dispositivo, bloquear ventas que excedan las existencias locales conocidas. Al sincronizar ventas completadas offline desde varios dispositivos en la misma tienda, el servidor acepta la venta como hecho histórico (idempotente por `operation_id`); si esto genera saldo negativo, marca `needs_stock_review = true` para alertar y permitir ajuste trazable posterior.
3. Confirmación: validar existencias vigentes, insertar venta y partidas, registrar movimientos y actualizar saldos dentro de una única transacción. Ante cualquier error, revertir todo.
4. Bloquear doble pulsación y usar identificador único de la operación para que un reintento no duplique una venta.
5. Cancelación: verificar estado `completed`, cambiar a `cancelled`, guardar motivo/fecha y revertir los movimientos correspondientes una sola vez, dentro de una transacción. No borrar ventas.
6. La cancelación supone que la mercancía vuelve al inventario. Si no regresa físicamente, usar un ajuste justificado; no confundir una venta cancelada con una devolución parcial.
7. Cambiar el nombre o precio actual de un producto no altera su historial: usar las instantáneas guardadas en `sale_items`.
8. Los movimientos de stock y notas posteriores deben ser trazables; no eliminar registros históricos desde la UI.
9. En el escaneo continuo de ventas, ignorar fotogramas repetidos del mismo código durante un cooldown de 2 segundos. Después del cooldown, permitir agregar de nuevo el mismo producto sin una acción intencional adicional; cada lectura aceptada agrega una unidad de venta (o el paso correspondiente a la escala del producto). Una lectura válida produce beep y vibración; los errores de stock, producto desactivado o código desconocido muestran un aviso.
10. Manejar permisos de cámara denegados, falta de cámara, códigos desconocidos, almacenamiento insuficiente y errores de base de datos con mensajes claros y alternativa manual.

## 7. Flujos y navegación

Navegación inferior propuesta: **Ventas · Almacén · Historial · Más**. Resumen, categorías y respaldos dentro de Más; ajustar la organización tras probarla con los usuarios.

### Venta normal

Nueva venta → escanear/buscar → revisar carrito → agregar nota opcional → confirmar → guardar transacción → mostrar folio.

### Producto sin código comercial

Almacén → nuevo producto → nombre y SKU (`MZ-100`) → precio y unidad → guardar → en Ventas, buscar `MZ-100` → añadir al carrito.

### Código desconocido

Escanear → no encontrado → ofrecer registrar producto o regresar → guardar catálogo → regresar al carrito conservando lo capturado.

### Entrada de mercancía

Almacén → producto → registrar entrada → cantidad y motivo/referencia opcional → confirmar → guardar movimiento y saldo.

### Cancelación

Historial → detalle → cancelar → motivo y confirmación → revertir inventario → mostrar estado cancelado.

## 8. Identidad visual y sistema de diseño

**Marca:** Vendo.  
**Empresa:** Eben Tec.  
**Eslogan:** Cada venta cuenta.  
**Estilo:** minimalista, moderno, compacto, utilitario; evitar gradientes innecesarios, tarjetas gigantes, sombras pesadas y exceso de colores.

### 8.1 Tipografía

Una sola familia: **Inter**, para el logotipo y la interfaz. Descargarla desde su sitio oficial, incluir la licencia y registrar los pesos como recursos locales. No descargar fuentes en tiempo de ejecución. Inter es la fuente elegida para reproducir el estilo del logotipo original; la fuente exacta del boceto anterior no estaba especificada.

| Token | Tamaño lógico | Peso | Interlineado orientativo |
| --- | ---: | ---: | ---: |
| `brand.logo` | 64 | 800 | 1.0 |
| `display.total` | 30–32 | 700 | 1.15 |
| `heading.screen` | 22–24 | 700 | 1.2 |
| `heading.section` | 16–18 | 600 | 1.3 |
| `body.default` | 14–16 | 400 | 1.45 |
| `body.emphasis` | 14–16 | 500/600 | 1.4 |
| `label.button` | 14–16 | 600 | 1.3 |
| `caption` | 12–13 | 400/500 | 1.4 |

Logotipo: `vendo.` en minúsculas, Inter ExtraBold 800, tracking aproximado de −4 px a tamaño 64; ajustar proporcionalmente cuando cambie de tamaño. El punto final es verde lima sobre fondo carbón. Usar cifras tabulares en importes, cantidades y tablas cuando sea posible. Respetar el escalado de texto del sistema y evitar que los importes se recorten.

### 8.2 Paleta de marca aprobada como punto de partida

| Token | HEX | Uso |
| --- | --- | --- |
| `brand.charcoal` | `#18181B` | Negro carbón, logotipo/fondo de marca, acción principal en modo claro |
| `brand.white` | `#FFFFFF` | Blanco, texto sobre carbón y superficies claras |
| `brand.lime` | `#A3E635` | Punto del logo, acento de marca, acción destacada en modo oscuro |

### 8.3 Colores de interfaz propuestos

Los siguientes colores son una extensión funcional de la paleta, no una redefinición de marca. Centralizar tokens semánticos en el tema; no usar hexadecimales dispersos en widgets.

| Token | Claro | Oscuro |
| --- | --- | --- |
| `background` | `#FAFAFA` | `#18181B` |
| `surface` | `#FFFFFF` | `#27272A` |
| `surfaceMuted` | `#F4F4F5` | `#303036` |
| `textPrimary` | `#18181B` | `#FAFAFA` |
| `textSecondary` | `#52525B` | `#D4D4D8` |
| `border` | `#E4E4E7` | `#3F3F46` |
| `primary` | `#18181B` | `#A3E635` |
| `onPrimary` | `#FFFFFF` | `#18181B` |
| `accent` | `#A3E635` | `#A3E635` |
| `success` | `#166534` | `#86EFAC` |
| `warning` | `#92400E` | `#FCD34D` |
| `error` | `#B91C1C` | `#FCA5A5` |

Usar texto carbón sobre fondos lima, no blanco sobre lima. No emplear el lima como texto pequeño sobre blanco. Verificar contraste de estados, controles y texto (objetivo WCAG AA); acompañar estados con texto/icono, nunca depender exclusivamente del color. Modo claro como punto de partida propuesto; oscuro mediante el mismo sistema de tokens, cuando se implemente.

### 8.4 Componentes y UX

- Espaciado base: 4, 8, 12, 16, 24, 32 dp; márgenes de pantalla: 16 dp.
- Radio de esquinas: 8–12 dp; botones de acción principal cómodos para una mano.
- Altura mínima de zonas táctiles: 48 dp. Iconos simples, consistentes y con etiquetas accesibles.
- Priorizar listas compactas con divisores suaves frente a una cuadrícula de tarjetas que desperdicie espacio.
- Pantalla Ventas: búsqueda y escáner arriba, carrito al centro, total y botón de confirmar accesibles abajo, notas opcionales sin estorbar.
- Almacén: nombre, SKU, cantidad y unidad claramente diferenciados del precio; acciones de entrada y ajuste visibles.
- Usar etiquetas en español, MXN y formatos locales; evitar tecnicismos como CRUD o SKU sin explicación al usuario final.
- Mostrar estados vacíos, errores recuperables y confirmaciones de acciones destructivas.
- No diseñar primero para escritorio ni obligar a usar gestos poco evidentes.

## 9. Plan incremental de implementación

No desarrollar todos los módulos en una sola interacción. Cada etapa debe poder revisarse y probarse antes de iniciar la siguiente.

| Etapa | Objetivo | Entrega verificable | Estado |
| --- | --- | --- | --- |
| 0 | Inicialización y Multi-tenant Auth | Monorepo (`backend/` FastAPI + Alembic + auth/empresas/tiendas/invitaciones; `mobile/` Flutter Etapa 0, tema, navegación y esquema base Drift); tests backend pasando | **Terminada** (backend verificado; Flutter pendiente de correr en Windows) |
| 1 | Catálogo y Sync base | CRUD lógico de productos/categorías por tienda + sincronización bidireccional offline/online | **Terminada** (backend verificado; Flutter pendiente de `build_runner` y tests en Windows) |
| 2 | Escaneo | Lectura real de códigos, permisos, control de repetición y alternativa manual; modo avión | **Terminada** (implementado en `mobile/`; pendiente de compilar y probar en Android) |
| 3 | Almacén | Entradas, ajustes, alertas de saldo negativo post-sync, historial y existencias | **Terminada** |
| 4 | Ventas | Carrito, cantidades, notas, confirmación transaccional offline y envío por outbox | **Terminada** |
| 5 | Historial | Detalle, notas posteriores, cancelación transaccional y protección contra duplicados | **Siguiente etapa** |
| 6 | Resumen y respaldo | Indicadores diarios por tienda, exportación y restauración verificadas | Pendiente |
| 7 | Validación MVP | Pruebas automatizadas, pruebas en teléfono real, modo avión, multi-dispositivo y recuperación | Pendiente |

### Estado actual para retomar el desarrollo

- **Última etapa implementada:** **Etapa 4 (Ventas)**.
- **Siguiente etapa por iniciar:** **Etapa 5 (Historial)**.
- **Backend (`backend/`):** migraciones Alembic (`0001_initial`, `0002_barcode`), endpoints auth/tenants/catalog/sales/sync (`sale_create` idempotente) y suite `pytest`.
- **Mobile (`mobile/`):** código de Etapas 0, 1, 2, 3 y 4 implementado con esquema Drift v2 (`local_sales`, `local_sale_items`), `SalesRepository` y pantalla `Nueva venta`.

En las etapas iniciales, usar datos de prueba separados de los datos reales; no llenar automáticamente la base de producción con ejemplos ficticios.

## 10. Criterios mínimos de aceptación del MVP

- Registrar un producto con código comercial y otro sin código (`MZ-100`).
- Registrar entrada de 50 bultos de maíz; vender 3 a $156; total $468, saldo 47; cancelar y verificar saldo 50. Una segunda cancelación no modifica el inventario.
- Una venta con cantidad superior al stock se rechaza sin cambios parciales.
- Repetir el intento de confirmación no duplica ventas ni movimientos.
- Simular un error en medio de una transacción: no quedan ventas parciales ni saldos inconsistentes.
- Cambiar el precio de catálogo después de vender: el historial mantiene el precio anterior.
- Verificar cálculo de una cantidad fraccionaria si la unidad es kg.
- Cerrar y reabrir la app: las ventas y productos persisten.
- Instalar, iniciar y operar sin internet, incluyendo escáner y fuentes locales, con permisos de cámara concedidos.
- Denegar cámara: las ventas siguen disponibles mediante búsqueda manual.
- Restaurar un respaldo válido y comparar catálogo, ventas, notas, movimientos y saldos; rechazar un respaldo incompatible o corrupto sin perder datos existentes.

## 11. Fuera de alcance inicial

Sistema de créditos o fiado, proveedores avanzados, métodos de pago integrados, impresoras térmicas, etiquetas imprimibles de código propio, facturación fiscal, promociones, devoluciones parciales, comercio electrónico y reportes avanzados. El soporte para códigos internos impresos (Code 128) es una posible mejora, no un requisito para vender productos sin código comercial.

La sincronización de catálogo, ventas e inventario debe preservar `company_id`, `store_id` y `operation_id` en todas las operaciones mutables para garantizar aislamiento multi-tenant e idempotencia ante reintentos sin conexión.

## 12. Protocolo para el asistente de programación

Este documento es contexto permanente. No implementes el producto completo al leerlo. Trabaja únicamente sobre la etapa o tarea solicitada por el usuario.

Antes de modificar código:

1. Lee este documento y revisa los archivos existentes del repositorio.
2. Identifica el alcance de la tarea, restricciones, archivos afectados y decisiones abiertas.
3. Presenta un plan breve y espera autorización cuando el usuario haya pedido plan o revisión antes de implementar.
4. No supongas requisitos nuevos ni reescribas módulos ajenos. Si una decisión no está definida y es reversible, propón un valor y decláralo; si cambia reglas de negocio o datos históricos, solicita aprobación antes de aplicarla.

Al implementar una tarea autorizada:

- Usa la arquitectura y los tokens existentes. Evita duplicar servicios, estilos y utilidades.
- Prioriza código claro, tipado, pequeñas funciones, manejo explícito de errores y tests de las reglas críticas.
- No introduzcas APIs remotas, cuentas, telemetría o permisos innecesarios.
- No elimines datos para solucionar errores de esquema: usa migraciones y pruebas de actualización.
- Ejecuta `dart format`, `flutter analyze` y las pruebas correspondientes cuando el entorno lo permita. Informa cuáles se ejecutaron realmente y cuáles faltan; no inventes resultados.
- Al finalizar, enumera archivos modificados, cambios realizados, decisiones y pendientes. No avances automáticamente a la siguiente etapa.
- Mantén este contexto actualizado cuando el usuario apruebe cambios de alcance, arquitectura o reglas.

### Primer mensaje sugerido para el agente

> Lee `docs/PROJECT_CONTEXT.md` y úsalo como fuente de contexto del producto. Quiero iniciar únicamente la etapa 0. Antes de escribir código, revisa el repositorio y presenta el plan para inicializar Flutter, configurar la arquitectura base, el tema de Vendo y la navegación. No implementes todavía productos, ventas ni inventario. Indica las dependencias necesarias, las decisiones pendientes y cómo comprobarás que esta etapa funciona. Espera mi autorización antes de modificar archivos.

### Decisiones pendientes de validación

- Dispositivo Android y versión mínima soportada; iOS y modo oscuro no son criterios de lanzamiento inicial.
- Confirmar si habrá venta por peso desde el MVP; escala de cantidades propuesta en este documento.
- Confirmar si siempre se registrará costo de compra y si se requieren notas posteriores múltiples.
- Confirmar política de stock negativo (se propone bloquearlo) y si el carrito debe recuperarse tras un cierre inesperado.
- Definir formato de respaldo y estrategia de distribución/actualización de la app.
- Verificar disponibilidad comercial de la marca Vendo y el dominio antes de publicarla.

## 13. Referencias técnicas

- Flutter: https://docs.flutter.dev/
- Drift: https://drift.simonbinder.eu/
- Riverpod: https://riverpod.dev/
- GoRouter: https://pub.dev/packages/go_router
- Mobile Scanner: https://pub.dev/packages/mobile_scanner
- Inter: https://fonts.google.com/specimen/Inter
