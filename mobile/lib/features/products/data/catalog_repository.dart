import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import 'package:vendo/core/database/vendo_database.dart';
import 'package:vendo/features/auth/data/auth_api_client.dart';
import 'package:vendo/features/products/data/catalog_sync_api.dart';
import 'package:vendo/features/products/domain/catalog_models.dart';

class CatalogValidationException implements Exception {
  CatalogValidationException(this.message);
  final String message;

  @override
  String toString() => message;
}

class SyncSummary {
  const SyncSummary({
    required this.pushedCount,
    required this.conflictCount,
    required this.pulledCategories,
    required this.pulledProducts,
    this.pulledSales = 0,
    this.productConflicts = const [],
  });

  final int pushedCount;
  final int conflictCount;
  final int pulledCategories;
  final int pulledProducts;
  final int pulledSales;
  final List<ProductSyncConflict> productConflicts;
}

class ProductSyncConflict {
  const ProductSyncConflict(this.local, this.remote, this.pendingSales);

  final ProductEntity local;
  final ProductEntity remote;
  final int pendingSales;

  bool get compatibleUnits =>
      local.unit == remote.unit && local.quantityScale == remote.quantityScale;
}

class SyncProcessingException implements Exception {
  const SyncProcessingException(this.step, this.errorType);

  final String step;
  final String errorType;
}

typedef CatalogStockSummary = ({
  int totalCount,
  int outOfStockCount,
  int lowStockCount,
});

class CatalogRepository {
  CatalogRepository({
    required VendoDatabase db,
    required CatalogSyncApi syncApi,
  })  : _db = db,
        _syncApi = syncApi;

  final VendoDatabase _db;
  final CatalogSyncApi _syncApi;
  static const _uuid = Uuid();

  Stream<List<CategoryEntity>> watchCategories({
    required String companyId,
    required String storeId,
  }) {
    final query = (_db.select(_db.localCategories)
          ..where((t) =>
              t.companyId.equals(companyId) &
              t.storeId.equals(storeId) &
              t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .watch();

    return query.map(
      (rows) => rows
          .map(
            (r) => CategoryEntity(
              id: r.id,
              companyId: r.companyId,
              storeId: r.storeId,
              name: r.name,
              version: r.version,
              createdAt: r.createdAt.toUtc(),
              updatedAt: r.updatedAt.toUtc(),
              deletedAt: r.deletedAt?.toUtc(),
            ),
          )
          .toList(),
    );
  }

  Stream<List<ProductEntity>> watchProducts({
    required String companyId,
    required String storeId,
    String query = '',
    String? categoryId,
    bool includeInactive = false,
    String stockFilter = 'all',
    int? limit,
  }) {
    final needle = query.trim().toLowerCase();
    final stmt = _db.select(_db.localProducts)
      ..where((t) {
        Expression<bool> cond =
            t.companyId.equals(companyId) & t.storeId.equals(storeId);
        if (!includeInactive) {
          cond = cond & t.isActive.equals(true);
        }
        if (categoryId != null) {
          cond = cond & t.categoryId.equals(categoryId);
        }
        if (stockFilter == 'out_of_stock') {
          cond = cond & t.stockQty.isSmallerOrEqualValue(0);
        } else if (stockFilter == 'low_stock') {
          cond = cond &
              t.stockQty.isBiggerThanValue(0) &
              ((t.minStockQty.isNotNull() &
                      t.stockQty.isSmallerOrEqual(t.minStockQty)) |
                  t.needsStockReview.equals(true));
        }
        if (needle.isNotEmpty) {
          cond = cond &
              (t.name.lower().contains(needle) |
                  t.sku.lower().contains(needle) |
                  (t.barcode.isNotNull() & t.barcode.lower().contains(needle)));
        }
        return cond;
      })
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);

    if (limit != null) {
      stmt.limit(limit);
    }

    return stmt.watch().map((rows) => rows.map(_mapProductRow).toList());
  }

  Stream<CatalogStockSummary> watchStockSummary({
    required String companyId,
    required String storeId,
    String query = '',
    String? categoryId,
    bool includeInactive = false,
  }) {
    final needle = query.trim().toLowerCase();
    final whereParts = <String>['company_id = ?', 'store_id = ?'];
    final vars = <Variable>[
      Variable.withString(companyId),
      Variable.withString(storeId),
    ];

    if (!includeInactive) {
      whereParts.add('is_active = 1');
    }
    if (categoryId != null) {
      whereParts.add('category_id = ?');
      vars.add(Variable.withString(categoryId));
    }
    if (needle.isNotEmpty) {
      final escaped = needle
          .replaceAll(r'\', r'\\')
          .replaceAll('%', r'\%')
          .replaceAll('_', r'\_');
      final pattern = '%$escaped%';
      whereParts.add(
        "(LOWER(name) LIKE ? ESCAPE '\\' OR LOWER(sku) LIKE ? ESCAPE '\\' "
        "OR (barcode IS NOT NULL AND LOWER(barcode) LIKE ? ESCAPE '\\'))",
      );
      vars.addAll([
        Variable.withString(pattern),
        Variable.withString(pattern),
        Variable.withString(pattern),
      ]);
    }

    final sql = 'SELECT '
        'COUNT(*) AS total_count, '
        'COALESCE(SUM(CASE WHEN stock_qty <= 0 THEN 1 ELSE 0 END), 0) AS out_of_stock_count, '
        'COALESCE(SUM(CASE WHEN stock_qty > 0 AND ((min_stock_qty IS NOT NULL AND stock_qty <= min_stock_qty) OR needs_stock_review = 1) THEN 1 ELSE 0 END), 0) AS low_stock_count '
        'FROM local_products '
        'WHERE ${whereParts.join(' AND ')}';

    return _db
        .customSelect(
          sql,
          variables: vars,
          readsFrom: {_db.localProducts},
        )
        .watchSingle()
        .map((row) => (
              totalCount: row.read<int>('total_count'),
              outOfStockCount: row.read<int>('out_of_stock_count'),
              lowStockCount: row.read<int>('low_stock_count'),
            ));
  }

  bool _belongsToUserOutboxRow(SyncOutboxData row, String? userId) {
    if (userId == null || row.entityType != 'quick_sale_favorite_set') {
      return true;
    }
    try {
      final decoded = jsonDecode(row.payloadJson);
      if (decoded is Map<String, dynamic>) {
        final rowUserId = decoded['user_id'] as String?;
        return rowUserId == null || rowUserId == userId;
      }
    } catch (_) {
      return true;
    }
    return true;
  }

  Stream<({Map<String, int> pending, int needsReview})> watchSyncQueue({
    required String companyId,
    required String storeId,
    String? userId,
  }) {
    final query = _db.select(_db.syncOutbox)
      ..where((t) =>
          t.companyId.equals(companyId) &
          t.storeId.equals(storeId) &
          (t.syncedAt.isNull() | t.lastError.isNotNull()));
    return query.watch().map((rows) {
      final pending = <String, int>{};
      var needsReview = 0;
      for (final row in rows) {
        if (!_belongsToUserOutboxRow(row, userId)) {
          continue;
        }
        if (row.syncedAt == null) {
          pending.update(row.entityType, (count) => count + 1,
              ifAbsent: () => 1);
        } else {
          needsReview++;
        }
      }
      return (pending: pending, needsReview: needsReview);
    });
  }

  static const offlineModeSettingKey = 'sync_offline_mode';

  Stream<bool> watchOfflineMode() {
    final query = _db.select(_db.localAppSettings)
      ..where((t) => t.key.equals(offlineModeSettingKey));
    return query.watchSingleOrNull().map((row) => row?.value == 'true');
  }

  Future<void> setOfflineMode(bool enabled) {
    return _db.into(_db.localAppSettings).insertOnConflictUpdate(
          LocalAppSettingsCompanion.insert(
            key: offlineModeSettingKey,
            value: enabled ? 'true' : 'false',
            updatedAt: DateTime.now().toUtc(),
          ),
        );
  }

  Stream<DateTime?> watchLastSync({
    required String companyId,
    required String storeId,
  }) {
    final query = _db.select(_db.syncCheckpoints)
      ..where((t) => t.companyId.equals(companyId) & t.storeId.equals(storeId));
    return query
        .watchSingleOrNull()
        .map((checkpoint) => checkpoint?.lastPullAt);
  }

  Future<ProductEntity?> getProductById({
    required String companyId,
    required String storeId,
    required String productId,
  }) async {
    final row = await (_db.select(_db.localProducts)
          ..where((t) =>
              t.id.equals(productId) &
              t.companyId.equals(companyId) &
              t.storeId.equals(storeId)))
        .getSingleOrNull();
    if (row == null) return null;
    return _mapProductRow(row);
  }

  /// Busca un producto en SQLite local por código de barras exacto o SKU (offline).
  Future<ProductEntity?> findByBarcodeOrSku({
    required String companyId,
    required String storeId,
    required String code,
    bool includeInactive = false,
  }) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty) return null;
    final skuCandidate = normalizeSku(trimmed);

    final rows = await (_db.select(_db.localProducts)
          ..where((t) {
            Expression<bool> cond = t.companyId.equals(companyId) &
                t.storeId.equals(storeId) &
                (t.barcode.equals(trimmed) | t.sku.equals(skuCandidate));
            if (!includeInactive) {
              cond = cond & t.isActive.equals(true);
            }
            return cond;
          })
          ..limit(2))
        .get();
    if (rows.isEmpty) return null;

    for (final row in rows) {
      if (row.barcode == trimmed) {
        return _mapProductRow(row);
      }
    }
    return _mapProductRow(rows.first);
  }

  ProductEntity _mapProductRow(LocalProduct row) {
    return ProductEntity(
      id: row.id,
      companyId: row.companyId,
      storeId: row.storeId,
      categoryId: row.categoryId,
      name: row.name,
      sku: row.sku,
      barcode: row.barcode,
      unit: row.unit,
      quantityScale: row.quantityScale,
      salePriceCents: row.salePriceCents,
      costPriceCents: row.costPriceCents,
      stockQty: row.stockQty,
      minStockQty: row.minStockQty,
      needsStockReview: row.needsStockReview,
      isActive: row.isActive,
      version: row.version,
      createdAt: row.createdAt.toUtc(),
      updatedAt: row.updatedAt.toUtc(),
    );
  }

  Future<void> createCategoryOffline({
    required String companyId,
    required String storeId,
    required String name,
  }) async {
    final cleaned = name.trim();
    if (cleaned.isEmpty) {
      throw CatalogValidationException(
          'El nombre de la categoría es obligatorio.');
    }
    final existing = await (_db.select(_db.localCategories)
          ..where((t) =>
              t.companyId.equals(companyId) &
              t.storeId.equals(storeId) &
              t.deletedAt.isNull()))
        .get();
    if (existing.any((c) => c.name.toLowerCase() == cleaned.toLowerCase())) {
      throw CatalogValidationException(
          'Ya existe una categoría con ese nombre en esta tienda.');
    }

    final id = _uuid.v4();
    final opId = _uuid.v4();
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      await _db.into(_db.localCategories).insert(
            LocalCategoriesCompanion.insert(
              id: id,
              companyId: companyId,
              storeId: storeId,
              name: cleaned,
              createdAt: now,
              updatedAt: now,
            ),
          );
      await _enqueueOutbox(
        operationId: opId,
        companyId: companyId,
        storeId: storeId,
        entityType: 'category_create',
        entityId: id,
        payload: {'name': cleaned},
        now: now,
      );
    });
  }

  Future<void> deleteCategoryOffline({
    required String companyId,
    required String storeId,
    required String categoryId,
  }) {
    return _db.transaction(() async {
      final now = DateTime.now().toUtc();
      final deleted = await (_db.update(_db.localCategories)
            ..where((t) =>
                t.companyId.equals(companyId) &
                t.storeId.equals(storeId) &
                t.id.equals(categoryId) &
                t.deletedAt.isNull()))
          .write(LocalCategoriesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
      ));
      if (deleted == 0) return;

      await (_db.update(_db.localProducts)
            ..where((t) =>
                t.companyId.equals(companyId) &
                t.storeId.equals(storeId) &
                t.categoryId.equals(categoryId)))
          .write(LocalProductsCompanion(
        categoryId: const Value(null),
        updatedAt: Value(now),
      ));
      await _enqueueOutbox(
        operationId: _uuid.v4(),
        companyId: companyId,
        storeId: storeId,
        entityType: 'category_delete',
        entityId: categoryId,
        payload: const {},
        now: now,
      );
    });
  }

  Future<String> createProductOffline({
    required String companyId,
    required String storeId,
    String? categoryId,
    required String name,
    required String sku,
    String? barcode,
    required String unit,
    required int quantityScale,
    required int salePriceCents,
    int? costPriceCents,
    int initialStockQty = 0,
    int? minStockQty,
  }) async {
    final cleanedName = name.trim();
    final normSku = normalizeSku(sku);
    final normBarcode = normalizeBarcode(barcode);
    final normUnit = unit.trim().toLowerCase();

    if (cleanedName.isEmpty || normSku.isEmpty) {
      throw CatalogValidationException('Nombre y SKU son obligatorios.');
    }
    if (salePriceCents < 0 || (costPriceCents != null && costPriceCents < 0)) {
      throw CatalogValidationException('Los precios no pueden ser negativos.');
    }
    if (initialStockQty < 0) {
      throw CatalogValidationException(
          'La existencia inicial no puede ser negativa.');
    }

    await _validateSkuAndBarcodeLocal(
      companyId: companyId,
      storeId: storeId,
      sku: normSku,
      barcode: normBarcode,
    );

    final id = _uuid.v4();
    final opId = _uuid.v4();
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      await _db.into(_db.localProducts).insert(
            LocalProductsCompanion.insert(
              id: id,
              companyId: companyId,
              storeId: storeId,
              categoryId: Value(categoryId),
              name: cleanedName,
              sku: normSku,
              barcode: Value(normBarcode),
              unit: Value(normUnit),
              quantityScale: Value(quantityScale),
              salePriceCents: salePriceCents,
              costPriceCents: Value(costPriceCents),
              stockQty: Value(initialStockQty),
              minStockQty: Value(minStockQty),
              createdAt: now,
              updatedAt: now,
            ),
          );

      if (initialStockQty > 0) {
        await _db.into(_db.localStockMovements).insert(
              LocalStockMovementsCompanion.insert(
                id: _uuid.v4(),
                companyId: companyId,
                storeId: storeId,
                productId: id,
                type: 'initial_stock',
                quantityDelta: initialStockQty,
                reason: const Value('Existencia inicial'),
                operationId: opId,
                createdAt: now,
              ),
            );
      }

      await _enqueueOutbox(
        operationId: opId,
        companyId: companyId,
        storeId: storeId,
        entityType: 'product_create',
        entityId: id,
        payload: {
          'category_id': categoryId,
          'name': cleanedName,
          'sku': normSku,
          'barcode': normBarcode,
          'unit': normUnit,
          'quantity_scale': quantityScale,
          'sale_price_cents': salePriceCents,
          'cost_price_cents': costPriceCents,
          'initial_stock_qty': initialStockQty,
          'min_stock_qty': minStockQty,
        },
        now: now,
      );
    });
    return id;
  }

  Future<void> updateProductOffline({
    required String companyId,
    required String storeId,
    required String productId,
    String? categoryId,
    bool clearCategory = false,
    required String name,
    required String sku,
    String? barcode,
    required String unit,
    required int quantityScale,
    required int salePriceCents,
    int? costPriceCents,
    int? minStockQty,
  }) async {
    final current = await getProductById(
      companyId: companyId,
      storeId: storeId,
      productId: productId,
    );
    if (current == null) {
      throw CatalogValidationException('Producto no encontrado.');
    }

    final cleanedName = name.trim();
    final normSku = normalizeSku(sku);
    final normBarcode = normalizeBarcode(barcode);
    final normUnit = unit.trim().toLowerCase();

    if (normUnit != current.unit || quantityScale != current.quantityScale) {
      final hasMoves = await (_db.select(_db.localStockMovements)
            ..where((t) =>
                t.storeId.equals(storeId) & t.productId.equals(productId))
            ..limit(1))
          .get();
      if (hasMoves.isNotEmpty) {
        throw CatalogValidationException(
          'No se puede cambiar la unidad o escala de un producto con movimientos históricos.',
        );
      }
    }

    await _validateSkuAndBarcodeLocal(
      companyId: companyId,
      storeId: storeId,
      sku: normSku,
      barcode: normBarcode,
      excludeProductId: productId,
    );

    final opId = _uuid.v4();
    final now = DateTime.now().toUtc();
    final nextCategoryId =
        clearCategory ? null : (categoryId ?? current.categoryId);

    await _db.transaction(() async {
      await (_db.update(_db.localProducts)
            ..where((t) => t.id.equals(productId)))
          .write(
        LocalProductsCompanion(
          categoryId: Value(nextCategoryId),
          name: Value(cleanedName),
          sku: Value(normSku),
          barcode: Value(normBarcode),
          unit: Value(normUnit),
          quantityScale: Value(quantityScale),
          salePriceCents: Value(salePriceCents),
          costPriceCents: Value(costPriceCents),
          minStockQty: Value(minStockQty),
          version: Value(current.version + 1),
          updatedAt: Value(now),
        ),
      );

      await _enqueueOutbox(
        operationId: opId,
        companyId: companyId,
        storeId: storeId,
        entityType: 'product_update',
        entityId: productId,
        payload: {
          'category_id': nextCategoryId,
          'clear_category': nextCategoryId == null,
          'name': cleanedName,
          'sku': normSku,
          'barcode': normBarcode,
          'clear_barcode': normBarcode == null,
          'unit': normUnit,
          'quantity_scale': quantityScale,
          'sale_price_cents': salePriceCents,
          'cost_price_cents': costPriceCents,
          'clear_cost_price': costPriceCents == null,
          'min_stock_qty': minStockQty,
          'clear_min_stock_qty': minStockQty == null,
          'expected_version': current.version,
        },
        now: now,
      );
    });
  }

  Future<void> deactivateProductOffline({
    required String companyId,
    required String storeId,
    required String productId,
  }) async {
    final current = await getProductById(
      companyId: companyId,
      storeId: storeId,
      productId: productId,
    );
    if (current == null || !current.isActive) return;

    final opId = _uuid.v4();
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      await (_db.update(_db.localProducts)
            ..where((t) => t.id.equals(productId)))
          .write(
        LocalProductsCompanion(
          isActive: const Value(false),
          version: Value(current.version + 1),
          updatedAt: Value(now),
        ),
      );
      await _enqueueOutbox(
        operationId: opId,
        companyId: companyId,
        storeId: storeId,
        entityType: 'product_deactivate',
        entityId: productId,
        payload: {'expected_version': current.version},
        now: now,
      );
    });
  }

  Future<void> restockProductOffline({
    required String companyId,
    required String storeId,
    required String productId,
    required int quantity,
    required int quantityScale,
  }) async {
    if (quantity <= 0 || quantity > 2147483647) {
      throw CatalogValidationException('Ingresa una cantidad positiva válida.');
    }
    await _db.transaction(() async {
      final products = _db.localProducts;
      final current = await (_db.select(products)
            ..where((t) =>
                t.id.equals(productId) &
                t.companyId.equals(companyId) &
                t.storeId.equals(storeId)))
          .getSingleOrNull();
      if (current == null || !current.isActive) {
        throw CatalogValidationException('El producto no está disponible.');
      }
      if (current.quantityScale != quantityScale) {
        throw CatalogValidationException(
            'La unidad cambió. Vuelve a abrir el producto.');
      }
      final newStock = current.stockQty + quantity;
      if (newStock > 2147483647) {
        throw CatalogValidationException(
            'La cantidad excede el límite de existencias.');
      }

      final now = DateTime.now().toUtc();
      final operationId = _uuid.v4();
      await (_db.update(products)..where((t) => t.id.equals(productId))).write(
        LocalProductsCompanion(
            stockQty: Value(newStock), updatedAt: Value(now)),
      );
      await _db.into(_db.localStockMovements).insert(
            LocalStockMovementsCompanion.insert(
              id: _uuid.v4(),
              companyId: companyId,
              storeId: storeId,
              productId: productId,
              type: 'restock',
              quantityDelta: quantity,
              operationId: operationId,
              createdAt: now,
            ),
          );
      await _enqueueOutbox(
        operationId: operationId,
        companyId: companyId,
        storeId: storeId,
        entityType: 'product_restock',
        entityId: productId,
        payload: {'quantity': quantity, 'quantity_scale': quantityScale},
        now: now,
      );
    });
  }

  Future<Set<String>> _salesReferencingProduct(ProductEntity product) async {
    final rows = await (_db.select(_db.localSaleItems)
          ..where((t) =>
              t.companyId.equals(product.companyId) &
              t.storeId.equals(product.storeId) &
              t.productId.equals(product.id)))
        .get();
    return rows.map((row) => row.saleId).toSet();
  }

  Future<void> resolveProductConflict(
    ProductSyncConflict conflict, {
    required bool linkToServer,
    String? sku,
    String? barcode,
  }) async {
    final remote = conflict.remote;
    await _db.transaction(() async {
      final local = await getProductById(
        companyId: remote.companyId,
        storeId: remote.storeId,
        productId: conflict.local.id,
      );
      if (local == null ||
          local.version != conflict.local.version ||
          local.sku != conflict.local.sku ||
          local.barcode != conflict.local.barcode ||
          local.id == remote.id) {
        throw CatalogValidationException(
            'La ficha cambió. Sincroniza y vuelve a abrir el conflicto.');
      }
      final outbox = _db.syncOutbox;
      final operations = await (_db.select(outbox)
            ..where((t) =>
                t.companyId.equals(local.companyId) &
                t.storeId.equals(local.storeId)))
          .get();
      final productOps = operations
          .where((op) =>
              op.entityId == local.id && op.entityType.startsWith('product_'))
          .toList();
      bool acknowledged(SyncOutboxData op) =>
          op.syncedAt != null && op.lastError == null;
      // An acknowledged identity may already be referenced by another device.
      if (!productOps.any((op) =>
              op.entityType == 'product_create' && op.lastError != null) ||
          productOps.any(acknowledged)) {
        throw CatalogValidationException(
            'Este producto ya tiene cambios aceptados o falta confirmar su alta. Conservamos ambas fichas para revisión.');
      }
      final saleIds = await _salesReferencingProduct(local);
      final saleOps = operations
          .where((op) =>
              saleIds.contains(op.entityId) &&
              op.entityType.startsWith('sale_'))
          .toList();
      if (saleIds.any((id) => !saleOps.any(
              (op) => op.entityId == id && op.entityType == 'sale_create')) ||
          saleOps.any(acknowledged)) {
        throw CatalogValidationException(
            'Hay ventas ya sincronizadas o sin operación de alta. Conservamos su referencia original.');
      }

      Future<void> requeue(SyncOutboxData op,
          {String? entityId, Map<String, dynamic>? payload}) {
        return (_db.update(outbox)
              ..where((t) => t.operationId.equals(op.operationId)))
            .write(
          SyncOutboxCompanion(
            entityId: entityId == null ? const Value.absent() : Value(entityId),
            payloadJson: payload == null
                ? const Value.absent()
                : Value(jsonEncode(payload)),
            syncedAt: const Value(null),
            lastError: const Value(null),
            retryCount: const Value(0),
          ),
        );
      }

      final products = _db.localProducts;
      final localQuery = _db.update(products)
        ..where((t) => t.id.equals(local.id));
      if (linkToServer) {
        if (!conflict.compatibleUnits || !remote.isActive) {
          throw CatalogValidationException(
              'Solo se pueden vincular productos activos con la misma unidad y escala.');
        }
        if (operations.any((op) =>
            op.entityId == remote.id &&
            op.entityType.startsWith('product_') &&
            !acknowledged(op))) {
          throw CatalogValidationException(
              'La ficha del servidor tiene cambios locales por revisar. Resuélvelos antes de vincular.');
        }
        final movements = _db.localStockMovements;
        final transfer = movements.productId.equals(local.id) &
            movements.type.equals('initial_stock').not();
        final moved =
            await (_db.select(movements)..where((_) => transfer)).get();
        final projectedStock = remote.stockQty +
            moved.fold<int>(0, (sum, item) => sum + item.quantityDelta);

        // Free the SKU and barcode while retaining the original local record.
        await localQuery.write(LocalProductsCompanion(
          sku: Value('VINCULADO-${_uuid.v4()}'),
          barcode: const Value(null),
          isActive: const Value(false),
        ));
        final remaining = <String, ProductSyncConflict>{};
        await _upsertProductFromServer(remote, remaining);
        if (remaining.isNotEmpty) {
          throw CatalogValidationException(
              'Otro producto también usa el código del servidor.');
        }
        final installed = await getProductById(
            companyId: remote.companyId,
            storeId: remote.storeId,
            productId: remote.id);
        if (installed == null) {
          throw CatalogValidationException(
              'No se pudo preparar la ficha del servidor. Sincroniza y vuelve a intentar.');
        }
        await (_db.update(products)..where((t) => t.id.equals(remote.id)))
            .write(
          LocalProductsCompanion(stockQty: Value(projectedStock)),
        );
        await (_db.update(_db.localSaleItems)
              ..where((t) => t.productId.equals(local.id)))
            .write(LocalSaleItemsCompanion(productId: Value(remote.id)));
        await (_db.update(movements)..where((_) => transfer))
            .write(LocalStockMovementsCompanion(productId: Value(remote.id)));
        for (final op in productOps) {
          if (op.entityType == 'product_restock') {
            await requeue(op, entityId: remote.id);
          } else {
            // The server's catalog fields and opening stock take precedence.
            await (_db.update(outbox)
                  ..where((t) => t.operationId.equals(op.operationId)))
                .write(
              SyncOutboxCompanion(
                  syncedAt: Value(DateTime.now().toUtc()),
                  lastError: const Value(null)),
            );
          }
        }
        for (final op in saleOps) {
          if (op.entityType != 'sale_create') {
            await requeue(op);
            continue;
          }
          final payload = jsonDecode(op.payloadJson) as Map<String, dynamic>;
          for (final item
              in (payload['items'] as List).cast<Map<String, dynamic>>()) {
            if (item['product_id'] == local.id) item['product_id'] = remote.id;
          }
          await requeue(op, payload: payload);
        }
      } else {
        final newSku = normalizeSku(sku ?? '');
        final newBarcode = normalizeBarcode(barcode);
        if (newSku.isEmpty ||
            newSku.length > 64 ||
            (newBarcode?.length ?? 0) > 64) {
          throw CatalogValidationException(
              'Escribe un SKU válido. Los códigos admiten hasta 64 caracteres.');
        }
        final remoteCodes = {
          normalizeSku(remote.sku),
          remote.barcode?.toUpperCase()
        };
        if (remoteCodes.contains(newSku) ||
            (newBarcode != null &&
                remoteCodes.contains(newBarcode.toUpperCase()))) {
          throw CatalogValidationException(
              'Usa códigos diferentes a los de la ficha del servidor.');
        }
        await _validateSkuAndBarcodeLocal(
            companyId: local.companyId,
            storeId: local.storeId,
            sku: newSku,
            barcode: newBarcode,
            excludeProductId: local.id);
        await localQuery.write(LocalProductsCompanion(
            sku: Value(newSku), barcode: Value(newBarcode)));
        for (final op in productOps) {
          final payload = jsonDecode(op.payloadJson) as Map<String, dynamic>;
          if (op.entityType == 'product_create' ||
              op.entityType == 'product_update') {
            payload['sku'] = newSku;
            payload['barcode'] = newBarcode;
            if (op.entityType == 'product_update') {
              payload['clear_barcode'] = newBarcode == null;
            }
          }
          await requeue(op, payload: payload);
        }
        for (final op in saleOps) {
          await requeue(op);
        }
      }
    });
  }

  Future<SyncSummary> syncStore({
    required String accessToken,
    required String companyId,
    required String storeId,
    String? userId,
    Future<void> Function(List<Map<String, dynamic>> sales)? onPullSales,
    Future<void> Function({
      required List<Map<String, dynamic>> sections,
      required List<Map<String, dynamic>> quickProducts,
      required List<Map<String, dynamic>> userFavorites,
    })? onPullQuickSale,
  }) async {
    var step = 'leer los cambios pendientes';
    try {
      final allPendingRows = await (_db.select(_db.syncOutbox)
            ..where((t) =>
                t.companyId.equals(companyId) &
                t.storeId.equals(storeId) &
                t.syncedAt.isNull())
            ..orderBy([
              (t) => OrderingTerm.asc(const CustomExpression<int>('rowid')),
            ]))
          .get();
      final pendingRows = allPendingRows
          .where((row) => _belongsToUserOutboxRow(row, userId))
          .toList();

      var pushedCount = 0;
      var conflictCount = 0;
      final productConflicts = <String, ProductSyncConflict>{};

      const batchSize = 200;
      for (var start = 0; start < pendingRows.length; start += batchSize) {
        step = 'preparar los cambios por enviar';
        final mutations = pendingRows
            .skip(start)
            .take(batchSize)
            .map(
              (row) => {
                'operation_id': row.operationId,
                'entity_type': row.entityType,
                'entity_id': row.entityId,
                'payload': jsonDecode(row.payloadJson) as Map<String, dynamic>,
              },
            )
            .toList();

        step = 'enviar los cambios o leer la respuesta del servidor';
        final outcomes = await _syncApi.pushMutations(
          accessToken: accessToken,
          storeId: storeId,
          mutations: mutations,
        );

        step = 'guardar en el teléfono el resultado del envío';
        final now = DateTime.now().toUtc();
        await _db.transaction(() async {
          final outcomeQuickSections = <Map<String, dynamic>>[];
          final outcomeQuickProducts = <Map<String, dynamic>>[];
          final outcomeQuickFavorites = <Map<String, dynamic>>[];

          for (final outcome in outcomes) {
            if (outcome.status == 'applied' || outcome.status == 'duplicate') {
              pushedCount += 1;
              await (_db.update(_db.syncOutbox)
                    ..where((t) => t.operationId.equals(outcome.operationId)))
                  .write(SyncOutboxCompanion(syncedAt: Value(now)));
              if (outcome.entityType == 'sale_create') {
                await (_db.update(_db.localSales)
                      ..where((t) =>
                          t.id.equals(outcome.entityId) &
                          t.storeId.equals(storeId)))
                    .write(LocalSalesCompanion(syncedAt: Value(now)));
              }
              final remoteSale = outcome.sale;
              if (remoteSale != null && remoteSale['status'] == 'cancelled') {
                final cancelledAt = remoteSale['cancelled_at'] as String?;
                await (_db.update(_db.localSales)
                      ..where((t) =>
                          t.id.equals(outcome.entityId) &
                          t.companyId.equals(companyId) &
                          t.storeId.equals(storeId)))
                    .write(LocalSalesCompanion(
                  status: const Value('cancelled'),
                  cancellationReason:
                      Value(remoteSale['cancellation_reason'] as String?),
                  cancelledAt: Value(
                      cancelledAt == null ? null : DateTime.parse(cancelledAt)),
                  syncedAt: Value(now),
                ));
              }
              if (outcome.category != null) {
                await _upsertCategoryFromServer(outcome.category!);
              }
              if (outcome.product != null) {
                await _upsertProductFromServer(
                    outcome.product!, productConflicts);
              }
              for (final touched in outcome.products) {
                await _upsertProductFromServer(touched, productConflicts);
              }
            } else {
              conflictCount += 1;
              await (_db.update(_db.syncOutbox)
                    ..where((t) => t.operationId.equals(outcome.operationId)))
                  .write(
                SyncOutboxCompanion(
                  retryCount: const Value(1),
                  lastError: Value(outcome.error ?? outcome.status),
                  syncedAt: Value(now),
                ),
              );
              if (outcome.category != null) {
                await _upsertCategoryFromServer(outcome.category!);
              }
              if (outcome.product != null) {
                await _upsertProductFromServer(
                    outcome.product!, productConflicts);
              }
            }
            if (outcome.quickSaleSection != null) {
              outcomeQuickSections.add(outcome.quickSaleSection!);
            }
            if (outcome.quickSaleProduct != null) {
              outcomeQuickProducts.add(outcome.quickSaleProduct!);
            }
            if (outcome.quickSaleFavorite != null) {
              outcomeQuickFavorites.add(outcome.quickSaleFavorite!);
            }
          }

          if (onPullQuickSale != null &&
              (outcomeQuickSections.isNotEmpty ||
                  outcomeQuickProducts.isNotEmpty ||
                  outcomeQuickFavorites.isNotEmpty)) {
            await onPullQuickSale(
              sections: outcomeQuickSections,
              quickProducts: outcomeQuickProducts,
              userFavorites: outcomeQuickFavorites,
            );
          }
        });
      }

      step = 'leer la fecha de la última sincronización';
      final checkpoint = await (_db.select(_db.syncCheckpoints)
            ..where((t) => t.storeId.equals(storeId)))
          .getSingleOrNull();

      step = 'descargar el catálogo y ventas actualizadas';
      final pulled = await _syncApi.pullDelta(
        accessToken: accessToken,
        storeId: storeId,
        since: checkpoint?.lastPullAt?.toUtc(),
        salesSince: checkpoint?.lastSalesPullAt?.toUtc(),
        includeAllSales: checkpoint?.lastSalesPullAt == null,
      );

      step = 'guardar en el teléfono el catálogo y ventas descargadas';
      await _db.transaction(() async {
        for (final cat in pulled.categories) {
          await _upsertCategoryFromServer(cat);
        }
        for (final prod in pulled.products) {
          await _upsertProductFromServer(prod, productConflicts);
        }
        if (onPullSales != null && pulled.sales.isNotEmpty) {
          await onPullSales(pulled.sales);
        }
        if (onPullQuickSale != null &&
            (pulled.quickSaleSections.isNotEmpty ||
                pulled.quickSaleProducts.isNotEmpty ||
                pulled.quickSaleUserFavorites.isNotEmpty)) {
          await onPullQuickSale(
            sections: pulled.quickSaleSections,
            quickProducts: pulled.quickSaleProducts,
            userFavorites: pulled.quickSaleUserFavorites,
          );
        }
        if (productConflicts.isEmpty || onPullSales != null) {
          await _db.into(_db.syncCheckpoints).insertOnConflictUpdate(
                SyncCheckpointsCompanion.insert(
                  storeId: storeId,
                  companyId: companyId,
                  lastPullAt: Value(
                    productConflicts.isEmpty
                        ? pulled.serverTime
                        : checkpoint?.lastPullAt,
                  ),
                  lastSalesPullAt: Value(
                    onPullSales != null
                        ? pulled.serverTime
                        : checkpoint?.lastSalesPullAt,
                  ),
                ),
              );
        }
      });

      return SyncSummary(
        pushedCount: pushedCount,
        conflictCount: conflictCount,
        pulledCategories: pulled.categories.length,
        pulledProducts: pulled.products
            .where((product) => !productConflicts.containsKey(product.id))
            .length,
        pulledSales: onPullSales == null ? 0 : pulled.sales.length,
        productConflicts: List.unmodifiable(productConflicts.values),
      );
    } on ApiException {
      rethrow;
    } catch (error) {
      final message = error.toString();
      final reason = switch (message) {
        _ when message.contains('UNIQUE constraint failed: local_products') =>
          'conflicto entre productos guardados',
        _ when message.contains('FOREIGN KEY constraint failed') =>
          'hay registros relacionados que faltan',
        _ => error.runtimeType.toString(),
      };
      throw SyncProcessingException(step, reason);
    }
  }

  Future<void> _validateSkuAndBarcodeLocal({
    required String companyId,
    required String storeId,
    required String sku,
    required String? barcode,
    String? excludeProductId,
  }) async {
    final products = await (_db.select(_db.localProducts)
          ..where(
              (t) => t.companyId.equals(companyId) & t.storeId.equals(storeId)))
        .get();

    for (final p in products) {
      if (excludeProductId != null && p.id == excludeProductId) continue;
      if (p.sku.toUpperCase() == sku.toUpperCase()) {
        throw CatalogValidationException(
            'Ya existe otro producto con ese código interno (SKU) en esta tienda.');
      }
      if (barcode != null && p.barcode == barcode) {
        throw CatalogValidationException(
            'Ya existe otro producto con ese código de barras en esta tienda.');
      }
      if ((p.barcode ?? '').toUpperCase() == sku.toUpperCase() ||
          (barcode != null && p.sku.toUpperCase() == barcode.toUpperCase())) {
        throw CatalogValidationException(
            'El código interno y el código de barras no pueden coincidir con otro producto.');
      }
    }
  }

  Future<void> _enqueueOutbox({
    required String operationId,
    required String companyId,
    required String storeId,
    required String entityType,
    required String entityId,
    required Map<String, dynamic> payload,
    required DateTime now,
  }) {
    return _db.into(_db.syncOutbox).insert(
          SyncOutboxCompanion.insert(
            operationId: operationId,
            companyId: companyId,
            storeId: storeId,
            entityType: entityType,
            entityId: entityId,
            payloadJson: jsonEncode(payload),
            createdAt: now,
          ),
        );
  }

  Future<bool> _hasPendingCategoryDeletion(String categoryId) async {
    final pending = await (_db.select(_db.syncOutbox)
          ..where((t) =>
              t.entityId.equals(categoryId) &
              t.entityType.equals('category_delete') &
              t.syncedAt.isNull())
          ..limit(1))
        .getSingleOrNull();
    return pending != null;
  }

  Future<void> _upsertCategoryFromServer(CategoryEntity cat) async {
    if (cat.deletedAt == null && await _hasPendingCategoryDeletion(cat.id)) {
      return;
    }
    await _db.into(_db.localCategories).insertOnConflictUpdate(
          LocalCategoriesCompanion.insert(
            id: cat.id,
            companyId: cat.companyId,
            storeId: cat.storeId,
            name: cat.name,
            version: Value(cat.version),
            createdAt: cat.createdAt,
            updatedAt: cat.updatedAt,
            deletedAt: Value(cat.deletedAt),
          ),
        );
  }

  Future<void> _upsertProductFromServer(
    ProductEntity prod,
    Map<String, ProductSyncConflict> conflicts,
  ) async {
    // Keep both identities intact. Sales and pending operations reference IDs.
    final collision = await (_db.select(_db.localProducts)
          ..where((t) {
            final barcode = prod.barcode;
            final sameCode = barcode == null
                ? t.sku.equals(prod.sku)
                : t.sku.equals(prod.sku) | t.barcode.equals(barcode);
            return t.storeId.equals(prod.storeId) &
                t.id.equals(prod.id).not() &
                sameCode;
          })
          ..limit(1))
        .getSingleOrNull();
    if (collision != null) {
      final local = _mapProductRow(collision);
      final sales = await _salesReferencingProduct(local);
      final pendingSales = await (_db.select(_db.localSales)
            ..where((t) => t.id.isIn(sales) & t.syncedAt.isNull()))
          .get();
      conflicts[prod.id] =
          ProductSyncConflict(local, prod, pendingSales.length);
      return;
    }
    final pendingRestock = await (_db.select(_db.syncOutbox)
          ..where((t) =>
              t.companyId.equals(prod.companyId) &
              t.storeId.equals(prod.storeId) &
              t.entityId.equals(prod.id) &
              t.entityType.equals('product_restock') &
              t.syncedAt.isNull())
          ..limit(1))
        .getSingleOrNull();
    if (pendingRestock != null) return;
    final pendingCancellation = await _db.customSelect(
      'SELECT 1 AS pending FROM sync_outbox o JOIN local_sale_items i '
      'ON i.sale_id = o.entity_id '
      'WHERE o.synced_at IS NULL AND o.entity_type = ? '
      'AND o.company_id = ? AND o.store_id = ? AND i.product_id = ? LIMIT 1',
      variables: [
        const Variable('sale_cancel'),
        Variable(prod.companyId),
        Variable(prod.storeId),
        Variable(prod.id)
      ],
    ).getSingleOrNull();
    if (pendingCancellation != null) return;
    final categoryId = prod.categoryId;
    final categoryIsBeingDeleted =
        categoryId != null && await _hasPendingCategoryDeletion(categoryId);
    await _db.into(_db.localProducts).insertOnConflictUpdate(
          LocalProductsCompanion.insert(
            id: prod.id,
            companyId: prod.companyId,
            storeId: prod.storeId,
            categoryId: Value(categoryIsBeingDeleted ? null : categoryId),
            name: prod.name,
            sku: prod.sku,
            barcode: Value(prod.barcode),
            unit: Value(prod.unit),
            quantityScale: Value(prod.quantityScale),
            salePriceCents: prod.salePriceCents,
            costPriceCents: Value(prod.costPriceCents),
            stockQty: Value(prod.stockQty),
            minStockQty: Value(prod.minStockQty),
            needsStockReview: Value(prod.needsStockReview),
            isActive: Value(prod.isActive),
            version: Value(prod.version),
            createdAt: prod.createdAt,
            updatedAt: prod.updatedAt,
          ),
        );
    conflicts.remove(prod.id);
  }
}
