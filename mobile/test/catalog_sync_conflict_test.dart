import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendo/core/database/vendo_database.dart';
import 'package:vendo/features/products/data/catalog_repository.dart';
import 'package:vendo/features/products/data/catalog_sync_api.dart';
import 'package:vendo/features/products/domain/catalog_models.dart';
import 'package:vendo/features/sales/data/sales_repository.dart';
import 'package:vendo/features/sales/domain/sale_models.dart';

void main() {
  test('Un SKU en conflicto no revierte el resto de la sincronización',
      () async {
    final db = VendoDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final api = _CatalogApi();
    final repo = CatalogRepository(db: db, syncApi: api);
    await repo.createProductOffline(
      companyId: 'company',
      storeId: 'store',
      name: 'Maíz local',
      sku: 'MZ-100',
      unit: 'pieza',
      quantityScale: 1,
      salePriceCents: 1000,
    );
    final before = await db.select(db.localProducts).getSingle();

    final summary = await repo.syncStore(
      accessToken: 'token',
      companyId: 'company',
      storeId: 'store',
    );

    final conflict = summary.productConflicts.single;
    expect(conflict.local.sku, 'MZ-100');
    expect(conflict.remote.id, 'remote');
    expect(summary.pulledProducts, 1);
    final stored = await db.select(db.localProducts).get();
    expect(stored.map((product) => product.id),
        unorderedEquals([before.id, 'other']));
    final operation = await db.select(db.syncOutbox).getSingle();
    expect(operation.entityId, before.id);
    expect(operation.lastError, 'El SKU ya existe.');
    expect(await db.select(db.syncCheckpoints).get(), isEmpty);

    await repo.resolveProductConflict(conflict,
        linkToServer: false, sku: 'MZ-101');
    final retried = await db.select(db.syncOutbox).getSingle();
    expect(retried.operationId, operation.operationId);
    expect(retried.syncedAt, isNull);
    expect(retried.lastError, isNull);
    expect(retried.payloadJson, contains('MZ-101'));
    expect(
        (await repo.getProductById(
                companyId: 'company', storeId: 'store', productId: before.id))
            ?.sku,
        'MZ-101');
  });

  test(
      'Vincular conserva el precio histórico y omite el stock inicial duplicado',
      () async {
    final db = VendoDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = CatalogRepository(db: db, syncApi: _CatalogApi());
    await repo.createProductOffline(
        companyId: 'company',
        storeId: 'store',
        name: 'Maíz local',
        sku: 'MZ-100',
        unit: 'pieza',
        quantityScale: 1,
        salePriceCents: 1000,
        initialStockQty: 20);
    final product =
        (await repo.watchProducts(companyId: 'company', storeId: 'store').first)
            .single;
    await SalesRepository(db: db).confirmSaleOffline(
        companyId: 'company',
        storeId: 'store',
        userId: 'user',
        items: [CartItem.fromProduct(product, quantity: 2)],
        operationId: 'sale-local-1');
    final summary = await repo.syncStore(
        accessToken: 'token', companyId: 'company', storeId: 'store');
    expect(summary.productConflicts.single.pendingSales, 1);
    await repo.resolveProductConflict(summary.productConflicts.single,
        linkToServer: true);

    final item = await db.select(db.localSaleItems).getSingle();
    expect(item.productId, 'remote');
    expect(item.unitPriceCents, 1000);
    final remote = await repo.getProductById(
        companyId: 'company', storeId: 'store', productId: 'remote');
    expect(remote?.stockQty, 8);
    expect(remote?.salePriceCents, 1200);
    final pending = (await db.select(db.syncOutbox).get())
        .where((op) => op.syncedAt == null)
        .single;
    expect(pending.operationId, 'sale-local-1');
    expect(pending.payloadJson, contains('"product_id":"remote"'));
  });
}

class _CatalogApi extends CatalogSyncApi {
  final _now = DateTime.utc(2026, 12, 4);

  ProductEntity _product(String id, String sku, String name) => ProductEntity(
        id: id,
        companyId: 'company',
        storeId: 'store',
        name: name,
        sku: sku,
        unit: 'pieza',
        quantityScale: 1,
        salePriceCents: 1200,
        stockQty: 10,
        needsStockReview: false,
        isActive: true,
        version: 1,
        createdAt: _now,
        updatedAt: _now,
      );

  @override
  Future<List<SyncPushOutcome>> pushMutations({
    required String accessToken,
    required String storeId,
    required List<Map<String, dynamic>> mutations,
  }) async =>
      [
        for (final mutation in mutations)
          SyncPushOutcome(
            operationId: mutation['operation_id'] as String,
            entityType: mutation['entity_type'] as String,
            entityId: mutation['entity_id'] as String,
            status: mutation['entity_type'] == 'product_create'
                ? 'conflict'
                : 'rejected',
            error: mutation['entity_type'] == 'product_create'
                ? 'El SKU ya existe.'
                : 'El producto no existe.',
            product: mutation['entity_type'] == 'product_create'
                ? _product('remote', 'MZ-100', 'Maíz remoto')
                : null,
          ),
      ];

  @override
  Future<SyncPullPayload> pullDelta({
    required String accessToken,
    required String storeId,
    DateTime? since,
    DateTime? salesSince,
    bool includeAllSales = false,
  }) async =>
      SyncPullPayload(
        serverTime: _now,
        categories: const [],
        products: [
          _product('remote', 'MZ-100', 'Maíz remoto'),
          _product('other', 'FJ-200', 'Frijol'),
        ],
      );
}
