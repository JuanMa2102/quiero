import 'package:drift/drift.dart';

/// Tiendas locales sincronizadas del usuario.
class LocalStores extends Table {
  TextColumn get id => text()();
  TextColumn get companyId => text()();
  TextColumn get name => text()();
  TextColumn get code => text()();
  TextColumn get role => text()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Categorías independientes por tienda en SQLite local.
class LocalCategories extends Table {
  TextColumn get id => text()();
  TextColumn get companyId => text()();
  TextColumn get storeId => text()();
  TextColumn get name => text()();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Productos por tienda en SQLite local (dinero en centavos, cantidades escaladas).
class LocalProducts extends Table {
  TextColumn get id => text()();
  TextColumn get companyId => text()();
  TextColumn get storeId => text()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get name => text()();
  TextColumn get sku => text()();
  TextColumn get barcode => text().nullable()();
  TextColumn get unit => text().withDefault(const Constant('pieza'))();
  IntColumn get quantityScale => integer().withDefault(const Constant(1))();
  IntColumn get salePriceCents => integer()();
  IntColumn get costPriceCents => integer().nullable()();
  IntColumn get stockQty => integer().withDefault(const Constant(0))();
  IntColumn get minStockQty => integer().nullable()();
  BoolColumn get needsStockReview =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Movimientos locales de inventario (el stock inicial se registra aquí).
class LocalStockMovements extends Table {
  TextColumn get id => text()();
  TextColumn get companyId => text()();
  TextColumn get storeId => text()();
  TextColumn get productId => text()();
  TextColumn get saleId => text().nullable()();
  TextColumn get saleItemId => text().nullable()();
  TextColumn get type => text()();
  IntColumn get quantityDelta => integer()();
  TextColumn get reason => text().nullable()();
  TextColumn get operationId => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Ventas locales (offline-first, dinero en centavos, estado completed/cancelled).
class LocalSales extends Table {
  TextColumn get id => text()();
  TextColumn get companyId => text()();
  TextColumn get storeId => text()();
  TextColumn get createdByUserId => text()();
  TextColumn get createdByUserName => text().nullable()();
  TextColumn get folio => text()();
  TextColumn get status => text().withDefault(const Constant('completed'))();
  TextColumn get paymentMethod => text().withDefault(const Constant('cash'))();
  IntColumn get totalCents => integer()();
  TextColumn get notes => text().nullable()();
  TextColumn get cancellationReason => text().nullable()();
  TextColumn get operationId => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get cancelledAt => dateTime().nullable()();
  DateTimeColumn get syncedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Partidas de venta locales con instantánea histórica de catálogo.
class LocalSaleItems extends Table {
  TextColumn get id => text()();
  TextColumn get companyId => text()();
  TextColumn get storeId => text()();
  TextColumn get saleId => text()();
  TextColumn get productId => text()();
  TextColumn get productNameSnapshot => text()();
  TextColumn get skuSnapshot => text()();
  TextColumn get unitSnapshot => text()();
  IntColumn get quantity => integer()();
  IntColumn get quantityScale => integer().withDefault(const Constant(1))();
  IntColumn get unitPriceCents => integer()();
  IntColumn get unitCostCents => integer().nullable()();
  IntColumn get subtotalCents => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Cola local (outbox) de operaciones pendientes por sincronizar con FastAPI.
class SyncOutbox extends Table {
  TextColumn get operationId => text()();
  TextColumn get companyId => text()();
  TextColumn get storeId => text()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  TextColumn get payloadJson => text()();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get syncedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {operationId};
}

/// Checkpoint de última sincronización pull por tienda.
class SyncCheckpoints extends Table {
  TextColumn get storeId => text()();
  TextColumn get companyId => text()();
  DateTimeColumn get lastPullAt => dateTime().nullable()();
  DateTimeColumn get lastSalesPullAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {storeId};
}

/// Secciones personalizables de Venta rápida por tienda (sincronizables).
class LocalQuickSaleSections extends Table {
  TextColumn get id => text()();
  TextColumn get companyId => text()();
  TextColumn get storeId => text()();
  TextColumn get name => text()();
  TextColumn get iconEmoji => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Configuración compartida por tienda de productos en Venta rápida (sincronizable).
class LocalQuickSaleProducts extends Table {
  TextColumn get productId => text()();
  TextColumn get companyId => text()();
  TextColumn get storeId => text()();
  TextColumn get sectionId => text().nullable()();
  BoolColumn get isQuickSale => boolean().withDefault(const Constant(false))();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  IntColumn get appliedCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastAppliedAt => dateTime().nullable()();
  DateTimeColumn get favoritedAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {productId};
}

/// Favoritos y frecuencia de Venta rápida aislados por usuario (sincronizables).
class LocalQuickSaleUserFavorites extends Table {
  TextColumn get productId => text()();
  TextColumn get userId => text()();
  TextColumn get companyId => text()();
  TextColumn get storeId => text()();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  IntColumn get appliedCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastAppliedAt => dateTime().nullable()();
  DateTimeColumn get favoritedAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {productId, userId};
}

/// Preferencias locales persistentes del dispositivo (no se sincronizan).
class LocalAppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
