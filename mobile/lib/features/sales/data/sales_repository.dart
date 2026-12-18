import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import 'package:vendo/core/database/vendo_database.dart';
import 'package:vendo/features/products/domain/catalog_models.dart';
import 'package:vendo/features/sales/domain/sale_models.dart';

class SaleValidationException implements Exception {
  SaleValidationException(this.message);
  final String message;

  @override
  String toString() => message;
}

typedef QuickSaleFilterCounts = ({
  int allActiveCount,
  int favoritesCount,
  int configuredCount,
  int noBarcodeCount,
  Map<String, int> bySectionId,
});

class SalesRepository {
  SalesRepository({required VendoDatabase db}) : _db = db;

  final VendoDatabase _db;
  static const _uuid = Uuid();

  /// Confirma y guarda una venta en SQLite local dentro de una única transacción.
  ///
  /// Valida existencias vigentes, inserta la venta y sus partidas con instantáneas
  /// históricas, registra los movimientos de inventario, descuenta el saldo de
  /// productos y encola la operación `sale_create` en el outbox.
  Future<SaleConfirmationReceipt> confirmSaleOffline({
    required String companyId,
    required String storeId,
    required String userId,
    String? userName,
    String paymentMethod = 'cash',
    required List<CartItem> items,
    String? notes,
    String? operationId,
    DateTime? nowUtcOverride,
  }) async {
    if (items.isEmpty) {
      throw SaleValidationException(
        'Agrega al menos un producto al carrito para confirmar la venta.',
      );
    }

    final opId = (operationId != null && operationId.trim().isNotEmpty)
        ? operationId.trim()
        : _uuid.v4();
    final cleanedNotes =
        (notes != null && notes.trim().isNotEmpty) ? notes.trim() : null;
    final cleanedUserName = _cleanOptionalName(userName);
    final normalizedPaymentMethod = _normalizePaymentMethod(paymentMethod);

    return _db.transaction(() async {
      final existing = await (_db.select(_db.localSales)
            ..where((t) =>
                t.companyId.equals(companyId) &
                t.storeId.equals(storeId) &
                t.operationId.equals(opId)))
          .getSingleOrNull();
      if (existing != null) {
        final existingItems = await (_db.select(_db.localSaleItems)
              ..where((t) => t.saleId.equals(existing.id)))
            .get();
        return SaleConfirmationReceipt(
          sale: _mapSale(existing, existingItems),
          itemCount: existingItems.length,
        );
      }

      final seenProductIds = <String>{};
      for (final item in items) {
        if (!seenProductIds.add(item.productId)) {
          throw SaleValidationException(
            'El producto "${item.productName}" aparece duplicado en el carrito.',
          );
        }
        if (item.quantity <= 0) {
          throw SaleValidationException(
            'La cantidad de "${item.productName}" debe ser mayor a cero.',
          );
        }
        if (item.unitPriceCents < 0) {
          throw SaleValidationException(
            'El precio de "${item.productName}" no es válido.',
          );
        }
      }

      final nowUtc = (nowUtcOverride ?? DateTime.now()).toUtc();
      final saleId = _uuid.v4();
      final folio = await _generateUniqueLocalFolio(
        storeId: storeId,
        localTime: nowUtc.toLocal(),
        saleId: saleId,
      );

      final itemEntities = <SaleItemEntity>[];
      final payloadItems = <Map<String, dynamic>>[];
      var totalCents = 0;

      final productUpdates = <({LocalProduct row, int newStock})>[];

      for (final item in items) {
        final product = await (_db.select(_db.localProducts)
              ..where((t) =>
                  t.id.equals(item.productId) &
                  t.companyId.equals(companyId) &
                  t.storeId.equals(storeId)))
            .getSingleOrNull();

        if (product == null) {
          throw SaleValidationException(
            'El producto "${item.productName}" ya no existe en esta tienda.',
          );
        }
        if (!product.isActive) {
          throw SaleValidationException(
            'El producto "${product.name}" está desactivado y no puede venderse.',
          );
        }
        if (product.stockQty < item.quantity) {
          final available = formatScaledQuantity(
            product.stockQty,
            product.quantityScale,
            product.unit,
          );
          throw SaleValidationException(
            'Existencia insuficiente para "${product.name}". Disponible: $available.',
          );
        }

        final subtotalCents = computeLineSubtotalCents(
          unitPriceCents: item.unitPriceCents,
          quantity: item.quantity,
          quantityScale: item.quantityScale,
        );
        totalCents += subtotalCents;

        final saleItemId = _uuid.v4();
        itemEntities.add(
          SaleItemEntity(
            id: saleItemId,
            companyId: companyId,
            storeId: storeId,
            saleId: saleId,
            productId: product.id,
            productNameSnapshot: item.productName,
            skuSnapshot: item.sku,
            unitSnapshot: item.unit,
            quantity: item.quantity,
            quantityScale: item.quantityScale,
            unitPriceCents: item.unitPriceCents,
            unitCostCents: item.unitCostCents,
            subtotalCents: subtotalCents,
          ),
        );
        payloadItems.add({
          'id': saleItemId,
          'product_id': product.id,
          'product_name_snapshot': item.productName,
          'sku_snapshot': item.sku,
          'unit_snapshot': item.unit,
          'quantity': item.quantity,
          'quantity_scale': item.quantityScale,
          'unit_price_cents': item.unitPriceCents,
          'unit_cost_cents': item.unitCostCents,
          'subtotal_cents': subtotalCents,
        });
        productUpdates.add(
          (row: product, newStock: product.stockQty - item.quantity),
        );
      }

      await _db.into(_db.localSales).insert(
            LocalSalesCompanion.insert(
              id: saleId,
              companyId: companyId,
              storeId: storeId,
              createdByUserId: userId,
              createdByUserName: Value(cleanedUserName),
              folio: folio,
              status: const Value('completed'),
              paymentMethod: Value(normalizedPaymentMethod),
              totalCents: totalCents,
              notes: Value(cleanedNotes),
              operationId: opId,
              createdAt: nowUtc,
            ),
          );

      for (var i = 0; i < itemEntities.length; i++) {
        final itemEntity = itemEntities[i];
        final update = productUpdates[i];

        await _db.into(_db.localSaleItems).insert(
              LocalSaleItemsCompanion.insert(
                id: itemEntity.id,
                companyId: companyId,
                storeId: storeId,
                saleId: saleId,
                productId: itemEntity.productId,
                productNameSnapshot: itemEntity.productNameSnapshot,
                skuSnapshot: itemEntity.skuSnapshot,
                unitSnapshot: itemEntity.unitSnapshot,
                quantity: itemEntity.quantity,
                quantityScale: Value(itemEntity.quantityScale),
                unitPriceCents: itemEntity.unitPriceCents,
                unitCostCents: Value(itemEntity.unitCostCents),
                subtotalCents: itemEntity.subtotalCents,
              ),
            );

        await _db.into(_db.localStockMovements).insert(
              LocalStockMovementsCompanion.insert(
                id: _uuid.v4(),
                companyId: companyId,
                storeId: storeId,
                productId: itemEntity.productId,
                saleId: Value(saleId),
                saleItemId: Value(itemEntity.id),
                type: 'sale',
                quantityDelta: -itemEntity.quantity,
                reason: Value('Venta $folio'),
                operationId: 'sale-item-${itemEntity.id}',
                createdAt: nowUtc,
              ),
            );

        await (_db.update(_db.localProducts)
              ..where((t) => t.id.equals(update.row.id)))
            .write(
          LocalProductsCompanion(
            stockQty: Value(update.newStock),
            updatedAt: Value(nowUtc),
          ),
        );

        await _incrementQuickSaleUsage(
          companyId: companyId,
          storeId: storeId,
          userId: userId,
          productId: itemEntity.productId,
          appliedAt: nowUtc,
        );
      }

      await _db.into(_db.syncOutbox).insert(
            SyncOutboxCompanion.insert(
              operationId: opId,
              companyId: companyId,
              storeId: storeId,
              entityType: 'sale_create',
              entityId: saleId,
              payloadJson: jsonEncode({
                'folio': folio,
                'payment_method': normalizedPaymentMethod,
                'total_cents': totalCents,
                'notes': cleanedNotes,
                'created_at': nowUtc.toIso8601String(),
                'items': payloadItems,
              }),
              createdAt: nowUtc,
            ),
          );

      final sale = SaleEntity(
        id: saleId,
        companyId: companyId,
        storeId: storeId,
        createdByUserId: userId,
        createdByUserName: cleanedUserName,
        folio: folio,
        status: 'completed',
        paymentMethod: normalizedPaymentMethod,
        totalCents: totalCents,
        notes: cleanedNotes,
        operationId: opId,
        createdAt: nowUtc,
        items: itemEntities,
      );

      return SaleConfirmationReceipt(
        sale: sale,
        itemCount: itemEntities.length,
      );
    });
  }

  Stream<QuickSaleFilterCounts> watchQuickSaleFilterCounts({
    required String companyId,
    required String storeId,
    required String userId,
  }) {
    final c = Variable.withString(companyId);
    final s = Variable.withString(storeId);
    final u = Variable.withString(userId);
    return _db
        .customSelect(
          "SELECT 'all' AS key, COUNT(*) AS cnt "
          'FROM local_products '
          'WHERE company_id = ? AND store_id = ? AND is_active = 1 '
          'UNION ALL '
          "SELECT 'favorites' AS key, COUNT(*) AS cnt "
          'FROM local_products p '
          'JOIN local_quick_sale_user_favorites f '
          'ON f.product_id = p.id AND f.user_id = ? '
          'WHERE p.company_id = ? AND p.store_id = ? AND p.is_active = 1 AND f.is_favorite = 1 '
          'UNION ALL '
          "SELECT 'configured' AS key, COUNT(*) AS cnt "
          'FROM local_products p '
          'JOIN local_quick_sale_products q ON q.product_id = p.id '
          'WHERE p.company_id = ? AND p.store_id = ? AND p.is_active = 1 '
          'AND (q.is_quick_sale = 1 OR q.section_id IS NOT NULL) '
          'UNION ALL '
          "SELECT 'no_barcode' AS key, COUNT(*) AS cnt "
          'FROM local_products '
          'WHERE company_id = ? AND store_id = ? AND is_active = 1 '
          "AND (barcode IS NULL OR barcode = '') "
          'UNION ALL '
          "SELECT 'sec:' || q.section_id AS key, COUNT(*) AS cnt "
          'FROM local_quick_sale_products q '
          'JOIN local_products p ON p.id = q.product_id '
          'WHERE p.company_id = ? AND p.store_id = ? AND p.is_active = 1 '
          'AND q.section_id IS NOT NULL '
          'GROUP BY q.section_id',
          variables: [c, s, u, c, s, c, s, c, s, c, s],
          readsFrom: {
            _db.localProducts,
            _db.localQuickSaleProducts,
            _db.localQuickSaleUserFavorites,
          },
        )
        .watch()
        .map((rows) {
          var allActiveCount = 0;
          var favoritesCount = 0;
          var configuredCount = 0;
          var noBarcodeCount = 0;
          final bySectionId = <String, int>{};
          for (final row in rows) {
            final key = row.read<String>('key');
            final cnt = row.read<int>('cnt');
            if (key == 'all') {
              allActiveCount = cnt;
            } else if (key == 'favorites') {
              favoritesCount = cnt;
            } else if (key == 'configured') {
              configuredCount = cnt;
            } else if (key == 'no_barcode') {
              noBarcodeCount = cnt;
            } else if (key.startsWith('sec:')) {
              bySectionId[key.substring(4)] = cnt;
            }
          }
          return (
            allActiveCount: allActiveCount,
            favoritesCount: favoritesCount,
            configuredCount: configuredCount,
            noBarcodeCount: noBarcodeCount,
            bySectionId: bySectionId,
          );
        });
  }

  Stream<List<QuickSaleSection>> watchQuickSaleSections({
    required String companyId,
    required String storeId,
  }) {
    final query = _db.select(_db.localQuickSaleSections)
      ..where((t) =>
          t.companyId.equals(companyId) &
          t.storeId.equals(storeId) &
          t.deletedAt.isNull())
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.createdAt),
        (t) => OrderingTerm.asc(t.name),
      ]);
    return query.watch().map(
          (rows) => rows
              .map(
                (r) => QuickSaleSection(
                  id: r.id,
                  companyId: r.companyId,
                  storeId: r.storeId,
                  name: r.name,
                  iconEmoji: r.iconEmoji,
                  sortOrder: r.sortOrder,
                  createdAt: r.createdAt.toUtc(),
                ),
              )
              .toList(),
        );
  }

  Future<void> _enqueueQuickSaleOutbox({
    required String companyId,
    required String storeId,
    required String entityType,
    required String entityId,
    required Map<String, dynamic> payload,
    required DateTime nowUtc,
  }) {
    return _db.into(_db.syncOutbox).insert(
          SyncOutboxCompanion.insert(
            operationId: _uuid.v4(),
            companyId: companyId,
            storeId: storeId,
            entityType: entityType,
            entityId: entityId,
            payloadJson: jsonEncode(payload),
            createdAt: nowUtc,
          ),
        );
  }

  Future<QuickSaleSection> createQuickSaleSection({
    required String companyId,
    required String storeId,
    required String name,
    String? iconEmoji,
  }) async {
    final cleaned = name.trim();
    final cleanedEmoji = _cleanOptionalName(iconEmoji);
    if (cleaned.isEmpty) {
      throw SaleValidationException('El nombre de la sección es obligatorio.');
    }
    if (cleaned.length > 60) {
      throw SaleValidationException(
          'El nombre no puede superar 60 caracteres.');
    }
    final existing = await (_db.select(_db.localQuickSaleSections)
          ..where((t) =>
              t.companyId.equals(companyId) &
              t.storeId.equals(storeId) &
              t.deletedAt.isNull()))
        .get();
    if (existing.any((s) => s.name.toLowerCase() == cleaned.toLowerCase())) {
      throw SaleValidationException(
          'Ya existe una sección de venta rápida llamada "$cleaned".');
    }

    final id = _uuid.v4();
    final nowUtc = DateTime.now().toUtc();
    final nextOrder = existing.isEmpty
        ? 0
        : (existing.map((s) => s.sortOrder).reduce((a, b) => a > b ? a : b) +
            1);
    await _db.transaction(() async {
      await _db.into(_db.localQuickSaleSections).insert(
            LocalQuickSaleSectionsCompanion.insert(
              id: id,
              companyId: companyId,
              storeId: storeId,
              name: cleaned,
              iconEmoji: Value(cleanedEmoji),
              sortOrder: Value(nextOrder),
              createdAt: nowUtc,
              updatedAt: Value(nowUtc),
            ),
          );
      await _enqueueQuickSaleOutbox(
        companyId: companyId,
        storeId: storeId,
        entityType: 'quick_sale_section_create',
        entityId: id,
        payload: {
          'name': cleaned,
          'icon_emoji': cleanedEmoji,
          'sort_order': nextOrder,
        },
        nowUtc: nowUtc,
      );
    });
    return QuickSaleSection(
      id: id,
      companyId: companyId,
      storeId: storeId,
      name: cleaned,
      iconEmoji: cleanedEmoji,
      sortOrder: nextOrder,
      createdAt: nowUtc,
    );
  }

  Future<void> updateQuickSaleSectionIcon({
    required String companyId,
    required String storeId,
    required String sectionId,
    String? iconEmoji,
  }) async {
    final cleanedEmoji = _cleanOptionalName(iconEmoji);
    final nowUtc = DateTime.now().toUtc();
    await _db.transaction(() async {
      final section = await (_db.select(_db.localQuickSaleSections)
            ..where((t) =>
                t.id.equals(sectionId) &
                t.companyId.equals(companyId) &
                t.storeId.equals(storeId) &
                t.deletedAt.isNull()))
          .getSingleOrNull();
      if (section == null) return;
      await (_db.update(_db.localQuickSaleSections)
            ..where((t) => t.id.equals(sectionId)))
          .write(
        LocalQuickSaleSectionsCompanion(
          iconEmoji: Value(cleanedEmoji),
          updatedAt: Value(nowUtc),
        ),
      );
      await _enqueueQuickSaleOutbox(
        companyId: companyId,
        storeId: storeId,
        entityType: 'quick_sale_section_create',
        entityId: sectionId,
        payload: {
          'name': section.name,
          'icon_emoji': cleanedEmoji,
          'sort_order': section.sortOrder,
        },
        nowUtc: nowUtc,
      );
    });
  }

  Future<void> deleteQuickSaleSection({
    required String companyId,
    required String storeId,
    required String sectionId,
  }) async {
    final nowUtc = DateTime.now().toUtc();
    await _db.transaction(() async {
      await (_db.update(_db.localQuickSaleProducts)
            ..where((t) =>
                t.companyId.equals(companyId) &
                t.storeId.equals(storeId) &
                t.sectionId.equals(sectionId)))
          .write(
        LocalQuickSaleProductsCompanion(
          sectionId: const Value(null),
          updatedAt: Value(nowUtc),
        ),
      );
      await (_db.update(_db.localQuickSaleSections)
            ..where((t) =>
                t.id.equals(sectionId) &
                t.companyId.equals(companyId) &
                t.storeId.equals(storeId)))
          .write(
        LocalQuickSaleSectionsCompanion(
          deletedAt: Value(nowUtc),
          updatedAt: Value(nowUtc),
        ),
      );
      await _enqueueQuickSaleOutbox(
        companyId: companyId,
        storeId: storeId,
        entityType: 'quick_sale_section_delete',
        entityId: sectionId,
        payload: {'deleted_at': nowUtc.toIso8601String()},
        nowUtc: nowUtc,
      );
    });
  }

  Stream<List<QuickSaleProduct>> watchQuickSaleProducts({
    required String companyId,
    required String storeId,
    required String userId,
    String query = '',
    String filter = 'all',
    String sortMode = 'picker',
    int? limit,
  }) {
    final products = _db.localProducts;
    final quick = _db.localQuickSaleProducts;
    final favs = _db.localQuickSaleUserFavorites;
    final needle = query.trim().toLowerCase();

    final joined = _db.select(products).join([
      leftOuterJoin(quick, quick.productId.equalsExp(products.id)),
      leftOuterJoin(
        favs,
        favs.productId.equalsExp(products.id) & favs.userId.equals(userId),
      ),
    ]);

    Expression<bool> cond = products.companyId.equals(companyId) &
        products.storeId.equals(storeId) &
        products.isActive.equals(true);

    if (needle.isNotEmpty) {
      cond = cond &
          (products.name.lower().contains(needle) |
              products.sku.lower().contains(needle) |
              (products.barcode.isNotNull() &
                  products.barcode.lower().contains(needle)));
    }

    if (filter == 'favorites') {
      cond = cond &
          coalesce([favs.isFavorite, const Constant(false)]).equals(true);
    } else if (filter == 'configured') {
      cond = cond &
          (coalesce([quick.isQuickSale, const Constant(false)]).equals(true) |
              quick.sectionId.isNotNull());
    } else if (filter == 'no_barcode') {
      cond = cond & (products.barcode.isNull() | products.barcode.equals(''));
    } else if (filter.startsWith('sec:')) {
      cond = cond & quick.sectionId.equals(filter.substring(4));
    }

    joined.where(cond);

    if (sortMode == 'manager') {
      joined.orderBy([
        OrderingTerm.desc(coalesce([favs.isFavorite, const Constant(false)])),
        OrderingTerm.asc(products.name.lower()),
      ]);
    } else if (filter == 'favorites') {
      joined.orderBy([
        OrderingTerm.desc(coalesce([favs.appliedCount, const Constant(0)])),
        OrderingTerm.desc(favs.lastAppliedAt),
        OrderingTerm.asc(favs.favoritedAt),
        OrderingTerm.asc(products.name.lower()),
      ]);
    } else {
      joined.orderBy([
        OrderingTerm.desc(coalesce([favs.appliedCount, const Constant(0)])),
        OrderingTerm.desc(favs.lastAppliedAt),
        OrderingTerm.desc(coalesce([favs.isFavorite, const Constant(false)])),
        OrderingTerm.desc(
            products.barcode.isNull() | products.barcode.equals('')),
        OrderingTerm.asc(products.name.lower()),
      ]);
    }

    if (limit != null) {
      joined.limit(limit);
    }

    return joined.watch().map((rows) {
      return rows.map((row) {
        final p = row.readTable(products);
        final q = row.readTableOrNull(quick);
        final f = row.readTableOrNull(favs);
        return QuickSaleProduct(
          product: ProductEntity(
            id: p.id,
            companyId: p.companyId,
            storeId: p.storeId,
            categoryId: p.categoryId,
            name: p.name,
            sku: p.sku,
            barcode: p.barcode,
            unit: p.unit,
            quantityScale: p.quantityScale,
            salePriceCents: p.salePriceCents,
            costPriceCents: p.costPriceCents,
            stockQty: p.stockQty,
            minStockQty: p.minStockQty,
            needsStockReview: p.needsStockReview,
            isActive: p.isActive,
            version: p.version,
            createdAt: p.createdAt.toUtc(),
            updatedAt: p.updatedAt.toUtc(),
          ),
          sectionId: q?.sectionId,
          isQuickSale: q?.isQuickSale ?? false,
          isFavorite: f?.isFavorite ?? false,
          appliedCount: f?.appliedCount ?? 0,
          lastAppliedAt: f?.lastAppliedAt?.toUtc(),
          favoritedAt: f?.favoritedAt?.toUtc(),
        );
      }).toList();
    });
  }

  Future<({bool isQuickSale, bool isFavorite, String? sectionId})>
      getQuickSalePreferences({
    required String companyId,
    required String storeId,
    required String userId,
    required String productId,
  }) async {
    final existingConfig = await (_db.select(_db.localQuickSaleProducts)
          ..where((t) =>
              t.productId.equals(productId) &
              t.companyId.equals(companyId) &
              t.storeId.equals(storeId)))
        .getSingleOrNull();
    final existingFav = await (_db.select(_db.localQuickSaleUserFavorites)
          ..where((t) =>
              t.productId.equals(productId) &
              t.userId.equals(userId) &
              t.companyId.equals(companyId) &
              t.storeId.equals(storeId)))
        .getSingleOrNull();
    final sectionId = existingConfig?.sectionId;
    return (
      isQuickSale: (existingConfig?.isQuickSale ?? false) || sectionId != null,
      isFavorite: existingFav?.isFavorite ?? false,
      sectionId: sectionId,
    );
  }

  Future<void> saveQuickSalePreferences({
    required String companyId,
    required String storeId,
    required String userId,
    required String productId,
    required bool isQuickSale,
    required bool isFavorite,
    String? sectionId,
  }) async {
    final effectiveSectionId = isQuickSale ? sectionId : null;
    final effectiveQuick = isQuickSale || effectiveSectionId != null;
    final effectiveFavorite = isQuickSale && isFavorite;
    final nowUtc = DateTime.now().toUtc();

    await _db.transaction(() async {
      final existingCfg = await (_db.select(_db.localQuickSaleProducts)
            ..where((t) => t.productId.equals(productId)))
          .getSingleOrNull();
      final cfgChanged = existingCfg == null
          ? (effectiveQuick || effectiveSectionId != null)
          : (existingCfg.isQuickSale != effectiveQuick ||
              existingCfg.sectionId != effectiveSectionId);

      if (existingCfg == null) {
        if (effectiveQuick || effectiveSectionId != null) {
          await _db.into(_db.localQuickSaleProducts).insert(
                LocalQuickSaleProductsCompanion.insert(
                  productId: productId,
                  companyId: companyId,
                  storeId: storeId,
                  sectionId: Value(effectiveSectionId),
                  isQuickSale: Value(effectiveQuick),
                  updatedAt: Value(nowUtc),
                ),
              );
        }
      } else if (cfgChanged) {
        await (_db.update(_db.localQuickSaleProducts)
              ..where((t) => t.productId.equals(productId)))
            .write(
          LocalQuickSaleProductsCompanion(
            sectionId: Value(effectiveSectionId),
            isQuickSale: Value(effectiveQuick),
            updatedAt: Value(nowUtc),
          ),
        );
      }

      if (cfgChanged) {
        await _enqueueQuickSaleOutbox(
          companyId: companyId,
          storeId: storeId,
          entityType: 'quick_sale_product_set',
          entityId: productId,
          payload: {
            'is_quick_sale': effectiveQuick,
            'section_id': effectiveSectionId,
          },
          nowUtc: nowUtc,
        );
      }

      final existingFav = await (_db.select(_db.localQuickSaleUserFavorites)
            ..where(
                (t) => t.productId.equals(productId) & t.userId.equals(userId)))
          .getSingleOrNull();
      final favChanged = existingFav == null
          ? effectiveFavorite
          : existingFav.isFavorite != effectiveFavorite;

      if (favChanged) {
        final nextFavoritedAt = effectiveFavorite
            ? ((existingFav?.isFavorite ?? false)
                ? (existingFav?.favoritedAt ?? nowUtc)
                : nowUtc)
            : null;
        if (existingFav == null) {
          await _db.into(_db.localQuickSaleUserFavorites).insert(
                LocalQuickSaleUserFavoritesCompanion.insert(
                  productId: productId,
                  userId: userId,
                  companyId: companyId,
                  storeId: storeId,
                  isFavorite: Value(effectiveFavorite),
                  favoritedAt: Value(nextFavoritedAt),
                  updatedAt: Value(nowUtc),
                ),
              );
        } else {
          await (_db.update(_db.localQuickSaleUserFavorites)
                ..where((t) =>
                    t.productId.equals(productId) & t.userId.equals(userId)))
              .write(
            LocalQuickSaleUserFavoritesCompanion(
              isFavorite: Value(effectiveFavorite),
              favoritedAt: Value(nextFavoritedAt),
              updatedAt: Value(nowUtc),
            ),
          );
        }
        await _enqueueQuickSaleOutbox(
          companyId: companyId,
          storeId: storeId,
          entityType: 'quick_sale_favorite_set',
          entityId: productId,
          payload: {
            'user_id': userId,
            'is_favorite': effectiveFavorite,
            'applied_count': existingFav?.appliedCount ?? 0,
            'last_applied_at':
                existingFav?.lastAppliedAt?.toUtc().toIso8601String(),
            'favorited_at': nextFavoritedAt?.toUtc().toIso8601String(),
          },
          nowUtc: nowUtc,
        );
      }
    });
  }

  Future<void> setQuickSaleEnabled({
    required String companyId,
    required String storeId,
    required String productId,
    required bool isQuickSale,
  }) async {
    final nowUtc = DateTime.now().toUtc();
    final nextSectionId = isQuickSale ? null : null;
    await _db.transaction(() async {
      final existing = await (_db.select(_db.localQuickSaleProducts)
            ..where((t) => t.productId.equals(productId)))
          .getSingleOrNull();
      final effectiveSectionId =
          isQuickSale ? existing?.sectionId : nextSectionId;
      if (existing == null) {
        if (!isQuickSale) return;
        await _db.into(_db.localQuickSaleProducts).insert(
              LocalQuickSaleProductsCompanion.insert(
                productId: productId,
                companyId: companyId,
                storeId: storeId,
                isQuickSale: const Value(true),
                updatedAt: Value(nowUtc),
              ),
            );
      } else {
        if (existing.isQuickSale == isQuickSale &&
            existing.sectionId == effectiveSectionId) {
          return;
        }
        await (_db.update(_db.localQuickSaleProducts)
              ..where((t) => t.productId.equals(productId)))
            .write(
          LocalQuickSaleProductsCompanion(
            isQuickSale: Value(isQuickSale),
            sectionId: Value(effectiveSectionId),
            updatedAt: Value(nowUtc),
          ),
        );
      }
      await _enqueueQuickSaleOutbox(
        companyId: companyId,
        storeId: storeId,
        entityType: 'quick_sale_product_set',
        entityId: productId,
        payload: {
          'is_quick_sale': isQuickSale,
          'section_id': effectiveSectionId,
        },
        nowUtc: nowUtc,
      );
    });
  }

  Future<bool> isQuickSaleFavorite({
    required String companyId,
    required String storeId,
    required String userId,
    required String productId,
  }) async {
    final existing = await (_db.select(_db.localQuickSaleUserFavorites)
          ..where((t) =>
              t.productId.equals(productId) &
              t.userId.equals(userId) &
              t.companyId.equals(companyId) &
              t.storeId.equals(storeId)))
        .getSingleOrNull();
    return existing?.isFavorite ?? false;
  }

  Future<bool> toggleQuickSaleFavorite({
    required String companyId,
    required String storeId,
    required String userId,
    required String productId,
  }) async {
    return _db.transaction(() async {
      final existing = await (_db.select(_db.localQuickSaleUserFavorites)
            ..where(
                (t) => t.productId.equals(productId) & t.userId.equals(userId)))
          .getSingleOrNull();
      final nextFavorite = !(existing?.isFavorite ?? false);
      final nowUtc = DateTime.now().toUtc();
      final nextFavoritedAt = nextFavorite ? nowUtc : null;
      if (existing == null) {
        await _db.into(_db.localQuickSaleUserFavorites).insert(
              LocalQuickSaleUserFavoritesCompanion.insert(
                productId: productId,
                userId: userId,
                companyId: companyId,
                storeId: storeId,
                isFavorite: Value(nextFavorite),
                favoritedAt: Value(nextFavoritedAt),
                updatedAt: Value(nowUtc),
              ),
            );
      } else {
        await (_db.update(_db.localQuickSaleUserFavorites)
              ..where((t) =>
                  t.productId.equals(productId) & t.userId.equals(userId)))
            .write(
          LocalQuickSaleUserFavoritesCompanion(
            isFavorite: Value(nextFavorite),
            favoritedAt: Value(nextFavoritedAt),
            updatedAt: Value(nowUtc),
          ),
        );
      }
      await _enqueueQuickSaleOutbox(
        companyId: companyId,
        storeId: storeId,
        entityType: 'quick_sale_favorite_set',
        entityId: productId,
        payload: {
          'user_id': userId,
          'is_favorite': nextFavorite,
          'applied_count': existing?.appliedCount ?? 0,
          'last_applied_at': existing?.lastAppliedAt?.toUtc().toIso8601String(),
          'favorited_at': nextFavoritedAt?.toUtc().toIso8601String(),
        },
        nowUtc: nowUtc,
      );
      return nextFavorite;
    });
  }

  Future<void> setQuickSaleFavorite({
    required String companyId,
    required String storeId,
    required String userId,
    required String productId,
    required bool isFavorite,
  }) async {
    await _db.transaction(() async {
      final existing = await (_db.select(_db.localQuickSaleUserFavorites)
            ..where(
                (t) => t.productId.equals(productId) & t.userId.equals(userId)))
          .getSingleOrNull();
      final nowUtc = DateTime.now().toUtc();
      final nextFavoritedAt = isFavorite ? nowUtc : null;
      if (existing == null) {
        if (!isFavorite) return;
        await _db.into(_db.localQuickSaleUserFavorites).insert(
              LocalQuickSaleUserFavoritesCompanion.insert(
                productId: productId,
                userId: userId,
                companyId: companyId,
                storeId: storeId,
                isFavorite: Value(isFavorite),
                favoritedAt: Value(nextFavoritedAt),
                updatedAt: Value(nowUtc),
              ),
            );
      } else if (existing.isFavorite != isFavorite) {
        await (_db.update(_db.localQuickSaleUserFavorites)
              ..where((t) =>
                  t.productId.equals(productId) & t.userId.equals(userId)))
            .write(
          LocalQuickSaleUserFavoritesCompanion(
            isFavorite: Value(isFavorite),
            favoritedAt: Value(nextFavoritedAt),
            updatedAt: Value(nowUtc),
          ),
        );
      } else {
        return;
      }
      await _enqueueQuickSaleOutbox(
        companyId: companyId,
        storeId: storeId,
        entityType: 'quick_sale_favorite_set',
        entityId: productId,
        payload: {
          'user_id': userId,
          'is_favorite': isFavorite,
          'applied_count': existing?.appliedCount ?? 0,
          'last_applied_at': existing?.lastAppliedAt?.toUtc().toIso8601String(),
          'favorited_at': nextFavoritedAt?.toUtc().toIso8601String(),
        },
        nowUtc: nowUtc,
      );
    });
  }

  Future<void> setQuickSaleProductSection({
    required String companyId,
    required String storeId,
    required String productId,
    String? sectionId,
  }) async {
    final nowUtc = DateTime.now().toUtc();
    await _db.transaction(() async {
      final existing = await (_db.select(_db.localQuickSaleProducts)
            ..where((t) => t.productId.equals(productId)))
          .getSingleOrNull();
      final nextQuickSale =
          sectionId != null ? true : (existing?.isQuickSale ?? false);
      if (existing == null) {
        if (sectionId == null) return;
        await _db.into(_db.localQuickSaleProducts).insert(
              LocalQuickSaleProductsCompanion.insert(
                productId: productId,
                companyId: companyId,
                storeId: storeId,
                sectionId: Value(sectionId),
                isQuickSale: const Value(true),
                updatedAt: Value(nowUtc),
              ),
            );
      } else if (existing.sectionId != sectionId ||
          existing.isQuickSale != nextQuickSale) {
        await (_db.update(_db.localQuickSaleProducts)
              ..where((t) => t.productId.equals(productId)))
            .write(
          LocalQuickSaleProductsCompanion(
            sectionId: Value(sectionId),
            isQuickSale: Value(nextQuickSale),
            updatedAt: Value(nowUtc),
          ),
        );
      } else {
        return;
      }
      await _enqueueQuickSaleOutbox(
        companyId: companyId,
        storeId: storeId,
        entityType: 'quick_sale_product_set',
        entityId: productId,
        payload: {
          'is_quick_sale': nextQuickSale,
          'section_id': sectionId,
        },
        nowUtc: nowUtc,
      );
    });
  }

  Future<void> _incrementQuickSaleUsage({
    required String companyId,
    required String storeId,
    required String userId,
    required String productId,
    required DateTime appliedAt,
  }) async {
    final existing = await (_db.select(_db.localQuickSaleUserFavorites)
          ..where(
              (t) => t.productId.equals(productId) & t.userId.equals(userId)))
        .getSingleOrNull();
    final nextCount = (existing?.appliedCount ?? 0) + 1;
    if (existing == null) {
      await _db.into(_db.localQuickSaleUserFavorites).insert(
            LocalQuickSaleUserFavoritesCompanion.insert(
              productId: productId,
              userId: userId,
              companyId: companyId,
              storeId: storeId,
              appliedCount: const Value(1),
              lastAppliedAt: Value(appliedAt),
              updatedAt: Value(appliedAt),
            ),
          );
    } else {
      await (_db.update(_db.localQuickSaleUserFavorites)
            ..where(
                (t) => t.productId.equals(productId) & t.userId.equals(userId)))
          .write(
        LocalQuickSaleUserFavoritesCompanion(
          appliedCount: Value(nextCount),
          lastAppliedAt: Value(appliedAt),
          updatedAt: Value(appliedAt),
        ),
      );
      if (existing.isFavorite) {
        await _enqueueQuickSaleOutbox(
          companyId: companyId,
          storeId: storeId,
          entityType: 'quick_sale_favorite_set',
          entityId: productId,
          payload: {
            'user_id': userId,
            'is_favorite': true,
            'applied_count': nextCount,
            'last_applied_at': appliedAt.toUtc().toIso8601String(),
            'favorited_at': existing.favoritedAt?.toUtc().toIso8601String(),
          },
          nowUtc: appliedAt,
        );
      }
    }
  }

  Future<void> restoreSyncedQuickSale({
    required String companyId,
    required String storeId,
    required String userId,
    required List<Map<String, dynamic>> sections,
    required List<Map<String, dynamic>> quickProducts,
    required List<Map<String, dynamic>> userFavorites,
  }) async {
    DateTime? parseDate(Object? value) =>
        value == null ? null : DateTime.parse(value as String).toUtc();

    final pendingRows = await (_db.select(_db.syncOutbox)
          ..where((t) =>
              t.companyId.equals(companyId) &
              t.storeId.equals(storeId) &
              t.syncedAt.isNull() &
              t.entityType.isIn(const [
                'quick_sale_section_create',
                'quick_sale_section_delete',
                'quick_sale_product_set',
                'quick_sale_favorite_set',
              ])))
        .get();

    final pendingSections = <String>{};
    final pendingQuickProducts = <String>{};
    final pendingFavoritesForUser = <String>{};
    for (final row in pendingRows) {
      if (row.entityType == 'quick_sale_section_create' ||
          row.entityType == 'quick_sale_section_delete') {
        pendingSections.add(row.entityId);
      } else if (row.entityType == 'quick_sale_product_set') {
        pendingQuickProducts.add(row.entityId);
      } else if (row.entityType == 'quick_sale_favorite_set') {
        final payload = jsonDecode(row.payloadJson) as Map<String, dynamic>;
        if (payload['user_id'] == userId) {
          pendingFavoritesForUser.add(row.entityId);
        }
      }
    }

    await _db.transaction(() async {
      for (final sec in sections) {
        if (sec['company_id'] != companyId || sec['store_id'] != storeId) {
          continue;
        }
        final id = sec['id'] as String;
        if (pendingSections.contains(id)) continue;
        await _db.into(_db.localQuickSaleSections).insertOnConflictUpdate(
              LocalQuickSaleSectionsCompanion.insert(
                id: id,
                companyId: companyId,
                storeId: storeId,
                name: sec['name'] as String,
                iconEmoji: Value(sec['icon_emoji'] as String?),
                sortOrder: Value(sec['sort_order'] as int? ?? 0),
                createdAt: parseDate(sec['created_at'])!,
                updatedAt: Value(parseDate(sec['updated_at'])),
                deletedAt: Value(parseDate(sec['deleted_at'])),
              ),
            );
      }

      for (final cfg in quickProducts) {
        if (cfg['company_id'] != companyId || cfg['store_id'] != storeId) {
          continue;
        }
        final productId = cfg['product_id'] as String;
        if (pendingQuickProducts.contains(productId)) continue;
        await _db.into(_db.localQuickSaleProducts).insertOnConflictUpdate(
              LocalQuickSaleProductsCompanion.insert(
                productId: productId,
                companyId: companyId,
                storeId: storeId,
                sectionId: Value(cfg['section_id'] as String?),
                isQuickSale: Value(cfg['is_quick_sale'] as bool? ?? false),
                updatedAt: Value(parseDate(cfg['updated_at'])),
              ),
            );
      }

      for (final fav in userFavorites) {
        if (fav['company_id'] != companyId ||
            fav['store_id'] != storeId ||
            fav['user_id'] != userId) {
          continue;
        }
        final productId = fav['product_id'] as String;
        if (pendingFavoritesForUser.contains(productId)) continue;
        await _db.into(_db.localQuickSaleUserFavorites).insertOnConflictUpdate(
              LocalQuickSaleUserFavoritesCompanion.insert(
                productId: productId,
                userId: userId,
                companyId: companyId,
                storeId: storeId,
                isFavorite: Value(fav['is_favorite'] as bool? ?? false),
                appliedCount: Value(fav['applied_count'] as int? ?? 0),
                lastAppliedAt: Value(parseDate(fav['last_applied_at'])),
                favoritedAt: Value(parseDate(fav['favorited_at'])),
                updatedAt: Value(parseDate(fav['updated_at'])),
              ),
            );
      }
    });
  }

  Future<SaleEntity?> getSaleById({
    required String companyId,
    required String storeId,
    required String saleId,
  }) async {
    final saleRow = await (_db.select(_db.localSales)
          ..where((t) =>
              t.id.equals(saleId) &
              t.companyId.equals(companyId) &
              t.storeId.equals(storeId)))
        .getSingleOrNull();
    if (saleRow == null) return null;
    final itemRows = await (_db.select(_db.localSaleItems)
          ..where((t) => t.saleId.equals(saleId)))
        .get();
    return _mapSale(saleRow, itemRows);
  }

  Future<void> restoreSyncedSales({
    required String companyId,
    required String storeId,
    required List<Map<String, dynamic>> sales,
  }) async {
    DateTime? date(Object? value) =>
        value == null ? null : DateTime.parse(value as String).toUtc();
    await _db.transaction(() async {
      for (final sale in sales) {
        if (sale['company_id'] != companyId || sale['store_id'] != storeId) {
          throw const FormatException('Venta de otra tienda.');
        }
        final id = sale['id'] as String;
        final folio = sale['folio'] as String;
        final operation = sale['operation_id'] as String;
        final pendingCancellation = await (_db.select(_db.syncOutbox)
              ..where((t) =>
                  t.companyId.equals(companyId) &
                  t.storeId.equals(storeId) &
                  t.entityId.equals(id) &
                  t.entityType.equals('sale_cancel') &
                  t.syncedAt.isNull())
              ..limit(1))
            .getSingleOrNull();
        final localCollision = await (_db.select(_db.localSales)
              ..where((t) =>
                  t.storeId.equals(storeId) &
                  t.id.equals(id).not() &
                  (t.folio.equals(folio) | t.operationId.equals(operation)))
              ..limit(1))
            .getSingleOrNull();
        if (localCollision != null) continue;

        final status = sale['status'] as String;
        final preserveCancellation =
            pendingCancellation != null && status != 'cancelled';
        await _db.into(_db.localSales).insertOnConflictUpdate(
              LocalSalesCompanion.insert(
                id: id,
                companyId: companyId,
                storeId: storeId,
                createdByUserId: sale['created_by_user_id'] as String,
                createdByUserName: Value(
                  _cleanOptionalName(sale['created_by_user_name'] as String?),
                ),
                folio: folio,
                operationId: operation,
                totalCents: sale['total_cents'] as int,
                paymentMethod: Value(
                  _normalizePaymentMethod(sale['payment_method'] as String?),
                ),
                status:
                    preserveCancellation ? const Value.absent() : Value(status),
                notes: Value(sale['notes'] as String?),
                cancellationReason: preserveCancellation
                    ? const Value.absent()
                    : Value(sale['cancellation_reason'] as String?),
                createdAt: date(sale['created_at'])!,
                cancelledAt: preserveCancellation
                    ? const Value.absent()
                    : Value(date(sale['cancelled_at'])),
                syncedAt: Value(date(sale['synced_at'])),
              ),
            );
        for (final item
            in (sale['items'] as List).cast<Map<String, dynamic>>()) {
          await _db.into(_db.localSaleItems).insertOnConflictUpdate(
                LocalSaleItemsCompanion.insert(
                  id: item['id'] as String,
                  companyId: companyId,
                  storeId: storeId,
                  saleId: id,
                  productId: item['product_id'] as String,
                  productNameSnapshot: item['product_name_snapshot'] as String,
                  skuSnapshot: item['sku_snapshot'] as String,
                  unitSnapshot: item['unit_snapshot'] as String,
                  quantity: item['quantity'] as int,
                  quantityScale: Value(item['quantity_scale'] as int),
                  unitPriceCents: item['unit_price_cents'] as int,
                  unitCostCents: Value(item['unit_cost_cents'] as int?),
                  subtotalCents: item['subtotal_cents'] as int,
                ),
              );
        }
        final notes = (sale['later_notes'] as List? ?? const [])
            .cast<Map<String, dynamic>>();
        for (final note in notes) {
          await _db.customStatement(
            'INSERT INTO local_sale_notes (id, sale_id, content, created_at) '
            'VALUES (?, ?, ?, ?) ON CONFLICT(id) DO NOTHING',
            [
              note['id'],
              id,
              note['content'],
              date(note['created_at'])!.toIso8601String()
            ],
          );
        }
      }
    });
  }

  Stream<List<SaleEntity>> watchSales({
    required String companyId,
    required String storeId,
    bool includeItems = false,
  }) {
    final sales = _db.localSales;
    final items = _db.localSaleItems;
    final query = _db.select(sales)
      ..where((t) => t.companyId.equals(companyId) & t.storeId.equals(storeId))
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    if (includeItems) {
      const noteCount = CustomExpression<int>(
        '(SELECT COUNT(*) FROM local_sale_notes WHERE sale_id = local_sales.id)',
      );
      final history = query
          .join([leftOuterJoin(items, items.saleId.equalsExp(sales.id))])
        ..addColumns([noteCount]);
      return history.watch().map((rows) {
        final salesById = <String, LocalSale>{};
        final itemsBySale = <String, List<LocalSaleItem>>{};
        final notesBySale = <String, int>{};
        for (final row in rows) {
          final sale = row.readTable(sales);
          salesById[sale.id] = sale;
          notesBySale[sale.id] = row.read(noteCount) ?? 0;
          final item = row.readTableOrNull(items);
          if (item != null) {
            (itemsBySale[sale.id] ??= []).add(item);
          }
        }
        return [
          for (final sale in salesById.values)
            _mapSale(sale, itemsBySale[sale.id] ?? const [],
                additionalNoteCount: notesBySale[sale.id] ?? 0),
        ];
      });
    }
    return query
        .watch()
        .map((rows) => rows.map((row) => _mapSale(row, const [])).toList());
  }

  Future<List<({String content, DateTime createdAt})>> getSaleNotes(
      SaleEntity sale) async {
    final rows = await _db.customSelect(
      'SELECT n.content, n.created_at FROM local_sale_notes n '
      'JOIN local_sales s ON s.id = n.sale_id '
      'WHERE s.id = ? AND s.company_id = ? AND s.store_id = ? '
      'ORDER BY n.created_at, n.id',
      variables: [
        Variable(sale.id),
        Variable(sale.companyId),
        Variable(sale.storeId)
      ],
    ).get();
    return rows
        .map((row) => (
              content: row.read<String>('content'),
              createdAt: DateTime.parse(row.read<String>('created_at')),
            ))
        .toList();
  }

  Future<void> updateSaleHistory({
    required String companyId,
    required String storeId,
    required String saleId,
    required String text,
    required bool cancel,
  }) async {
    final content = text.trim();
    if (content.isEmpty || content.length > 1000) {
      throw SaleValidationException('Escribe entre 1 y 1000 caracteres.');
    }
    await _db.transaction(() async {
      final sale = await getSaleById(
        companyId: companyId,
        storeId: storeId,
        saleId: saleId,
      );
      if (sale == null) throw SaleValidationException('Venta no encontrada.');
      final now = DateTime.now().toUtc();
      final operationId = _uuid.v4();
      if (cancel) {
        final updated = await (_db.update(_db.localSales)
              ..where((t) =>
                  t.id.equals(saleId) &
                  t.companyId.equals(companyId) &
                  t.storeId.equals(storeId) &
                  t.status.equals('completed')))
            .write(LocalSalesCompanion(
          status: const Value('cancelled'),
          cancelledAt: Value(now),
          cancellationReason: Value(content),
        ));
        if (updated == 0) {
          throw SaleValidationException('La venta ya está cancelada.');
        }
        for (final item in sale.items) {
          final affected = await _db.customUpdate(
            'UPDATE local_products SET stock_qty = stock_qty + ?, updated_at = ? '
            'WHERE id = ? AND company_id = ? AND store_id = ?',
            variables: [
              Variable(item.quantity),
              Variable(now),
              Variable(item.productId),
              Variable(companyId),
              Variable(storeId)
            ],
            updates: {_db.localProducts},
          );
          if (affected != 1) {
            throw SaleValidationException(
                'No se pudo devolver ${item.productNameSnapshot} al inventario.');
          }
          await _db.into(_db.localStockMovements).insert(
                LocalStockMovementsCompanion.insert(
                  id: _uuid.v4(),
                  companyId: companyId,
                  storeId: storeId,
                  productId: item.productId,
                  saleId: Value(saleId),
                  saleItemId: Value(item.id),
                  type: 'sale_cancellation',
                  quantityDelta: item.quantity,
                  reason: Value(content),
                  operationId: 'sale-cancel-${item.id}',
                  createdAt: now,
                ),
              );
        }
      } else {
        await _db.customStatement(
          'INSERT INTO local_sale_notes (id, sale_id, content, created_at) '
          'VALUES (?, ?, ?, ?)',
          [operationId, saleId, content, now.toIso8601String()],
        );
        _db.notifyUpdates({TableUpdate.onTable(_db.localSales)});
      }
      await _db.into(_db.syncOutbox).insert(SyncOutboxCompanion.insert(
            operationId: operationId,
            companyId: companyId,
            storeId: storeId,
            entityType: cancel ? 'sale_cancel' : 'sale_note',
            entityId: saleId,
            payloadJson: jsonEncode({
              'content': content,
              'created_at': now.toIso8601String(),
            }),
            createdAt: now,
          ));
    });
  }

  Future<String> _generateUniqueLocalFolio({
    required String storeId,
    required DateTime localTime,
    required String saleId,
  }) async {
    var candidate = generateLocalSaleFolio(localTime, saleId);
    while (true) {
      final exists = await (_db.select(_db.localSales)
            ..where(
                (t) => t.storeId.equals(storeId) & t.folio.equals(candidate))
            ..limit(1))
          .getSingleOrNull();
      if (exists == null) return candidate;
      candidate = generateLocalSaleFolio(localTime, _uuid.v4());
    }
  }

  String? _cleanOptionalName(String? value) {
    final trimmed = value?.trim();
    return (trimmed != null && trimmed.isNotEmpty) ? trimmed : null;
  }

  String _normalizePaymentMethod(String? value) =>
      value?.trim().toLowerCase() == 'card' ? 'card' : 'cash';

  SaleEntity _mapSale(LocalSale row, List<LocalSaleItem> itemRows,
      {int additionalNoteCount = 0}) {
    return SaleEntity(
      id: row.id,
      companyId: row.companyId,
      storeId: row.storeId,
      createdByUserId: row.createdByUserId,
      createdByUserName: row.createdByUserName,
      folio: row.folio,
      status: row.status,
      paymentMethod: _normalizePaymentMethod(row.paymentMethod),
      totalCents: row.totalCents,
      notes: row.notes,
      additionalNoteCount: additionalNoteCount,
      cancellationReason: row.cancellationReason,
      operationId: row.operationId,
      createdAt: row.createdAt.toUtc(),
      cancelledAt: row.cancelledAt?.toUtc(),
      syncedAt: row.syncedAt?.toUtc(),
      items: itemRows
          .map(
            (i) => SaleItemEntity(
              id: i.id,
              companyId: i.companyId,
              storeId: i.storeId,
              saleId: i.saleId,
              productId: i.productId,
              productNameSnapshot: i.productNameSnapshot,
              skuSnapshot: i.skuSnapshot,
              unitSnapshot: i.unitSnapshot,
              quantity: i.quantity,
              quantityScale: i.quantityScale,
              unitPriceCents: i.unitPriceCents,
              unitCostCents: i.unitCostCents,
              subtotalCents: i.subtotalCents,
            ),
          )
          .toList(),
    );
  }
}
