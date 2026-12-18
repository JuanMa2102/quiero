import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vendo/app/theme/vendo_theme.dart';
import 'package:vendo/core/database/vendo_database.dart';
import 'package:vendo/features/auth/domain/auth_models.dart';
import 'package:vendo/features/auth/presentation/auth_controller.dart';
import 'package:vendo/features/products/data/catalog_repository.dart';
import 'package:vendo/features/products/data/catalog_sync_api.dart';
import 'package:vendo/features/products/domain/catalog_models.dart';
import 'package:vendo/features/products/presentation/catalog_controller.dart';
import 'package:vendo/features/products/presentation/catalog_screen.dart';
import 'package:vendo/features/products/presentation/product_form_screen.dart';
import 'package:vendo/features/sales/data/sales_repository.dart';
import 'package:vendo/features/sales/domain/sale_models.dart';
import 'package:vendo/features/sales/presentation/new_sale_screen.dart';
import 'package:vendo/features/sales/presentation/sales_controller.dart';
import 'package:vendo/features/sales/presentation/sales_history_screen.dart';

class _TestAuthController extends AuthController {
  _TestAuthController(this._session);
  final AuthSession _session;

  @override
  AuthState build() => AuthState(session: _session);
}

void main() {
  test('Restaura una venta en una instalación nueva sin duplicar sus notas',
      () async {
    final db = VendoDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = SalesRepository(db: db);
    const when = '2026-12-04T20:00:00Z';
    final sales = <Map<String, dynamic>>[
      {
        'id': 'sale',
        'company_id': 'company',
        'store_id': 'store',
        'created_by_user_id': 'user',
        'folio': 'V-001',
        'operation_id': 'op-sale',
        'status': 'cancelled',
        'total_cents': 3500,
        'notes': 'Nota inicial',
        'cancellation_reason': 'Devolución',
        'created_at': when,
        'cancelled_at': when,
        'synced_at': when,
        'items': [
          {
            'id': 'item',
            'product_id': 'product',
            'product_name_snapshot': 'Maíz',
            'sku_snapshot': 'MZ',
            'unit_snapshot': 'kg',
            'quantity': 1000,
            'quantity_scale': 1000,
            'unit_price_cents': 3500,
            'unit_cost_cents': 2100,
            'subtotal_cents': 3500,
          },
        ],
        'later_notes': [
          {'id': 'note', 'content': 'Nota posterior', 'created_at': when}
        ],
      },
    ];
    for (var attempt = 0; attempt < 2; attempt++) {
      await repo.restoreSyncedSales(
          companyId: 'company', storeId: 'store', sales: sales);
    }
    final history = await repo
        .watchSales(companyId: 'company', storeId: 'store', includeItems: true)
        .first;
    final sale = history.single;
    expect(sale.status, 'cancelled');
    expect(sale.noteCount, 2);
    expect(sale.items.single.unitCostCents, 2100);
    expect(await db.select(db.localStockMovements).get(), isEmpty);
    expect(await db.select(db.syncOutbox).get(), isEmpty);
  });

  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('Cálculos de dinero y folio', () {
    test('computeLineSubtotalCents usa aritmética entera half-up', () {
      expect(
        computeLineSubtotalCents(
          unitPriceCents: 15600,
          quantity: 3,
          quantityScale: 1,
        ),
        46800,
      );
      // 1.250 kg * $42.05 = $52.5625 -> 5256 centavos
      expect(
        computeLineSubtotalCents(
          unitPriceCents: 4205,
          quantity: 1250,
          quantityScale: 1000,
        ),
        5256,
      );
      // 0.500 kg * $10.01 = $5.005 -> half-up 501 centavos
      expect(
        computeLineSubtotalCents(
          unitPriceCents: 1001,
          quantity: 500,
          quantityScale: 1000,
        ),
        501,
      );
    });

    test('generateLocalSaleFolio genera formato legible y determinista', () {
      final folio = generateLocalSaleFolio(
        DateTime(2026, 12, 3, 19, 30),
        'a1b2c3d4-1111-2222-3333-444455556666',
      );
      expect(folio, 'V-20261203-A1B2C3');
    });
  });

  group('SalesRepository offline + Drift', () {
    late VendoDatabase db;
    late CatalogRepository catalogRepo;
    late SalesRepository salesRepo;

    const companyId = '11111111-1111-4111-8111-111111111111';
    const storeId = '22222222-2222-4222-8222-222222222222';
    const userId = '33333333-3333-4333-8333-333333333333';

    setUp(() {
      db = VendoDatabase(NativeDatabase.memory());
      catalogRepo = CatalogRepository(db: db, syncApi: CatalogSyncApi());
      salesRepo = SalesRepository(db: db);
    });

    tearDown(() async {
      await db.close();
    });

    test('elimina la categoría offline y conserva el producto y su stock',
        () async {
      await catalogRepo.createCategoryOffline(
        companyId: companyId,
        storeId: storeId,
        name: 'Abarrotes',
      );
      final category = (await catalogRepo
              .watchCategories(companyId: companyId, storeId: storeId)
              .first)
          .single;
      await catalogRepo.createProductOffline(
        companyId: companyId,
        storeId: storeId,
        categoryId: category.id,
        name: 'Arroz',
        sku: 'ARROZ',
        unit: 'pieza',
        quantityScale: 1,
        salePriceCents: 2500,
        initialStockQty: 3,
      );

      for (var attempt = 0; attempt < 2; attempt++) {
        await catalogRepo.deleteCategoryOffline(
          companyId: companyId,
          storeId: storeId,
          categoryId: category.id,
        );
      }

      expect(
        await catalogRepo
            .watchCategories(companyId: companyId, storeId: storeId)
            .first,
        isEmpty,
      );
      final product = (await db.select(db.localProducts).get()).single;
      expect(product.categoryId, isNull);
      expect(product.stockQty, 3);
      expect(product.isActive, isTrue);
      final outbox = await db.select(db.syncOutbox).get();
      final deletion =
          outbox.where((row) => row.entityType == 'category_delete').single;
      expect(deletion.entityId, category.id);
    });

    test(
      'confirma venta transaccional, descuenta stock, crea movimiento/outbox y preserva precio histórico',
      () async {
        await catalogRepo.createProductOffline(
          companyId: companyId,
          storeId: storeId,
          name: 'Bulto de Maíz Blanco',
          sku: 'MZ-100',
          unit: 'bulto',
          quantityScale: 1,
          salePriceCents: 15600,
          costPriceCents: 12000,
          initialStockQty: 50,
        );

        final products = await catalogRepo
            .watchProducts(companyId: companyId, storeId: storeId)
            .first;
        final maiz = products.single;

        final receipt = await salesRepo.confirmSaleOffline(
          companyId: companyId,
          storeId: storeId,
          userId: userId,
          items: [CartItem.fromProduct(maiz, quantity: 3)],
          notes: 'Cliente Doña Rosa',
          operationId: 'op-sale-0001',
        );

        expect(receipt.sale.totalCents, 46800);
        expect(receipt.sale.notes, 'Cliente Doña Rosa');
        expect(receipt.sale.items.single.subtotalCents, 46800);

        final updatedMaiz = await catalogRepo.getProductById(
          companyId: companyId,
          storeId: storeId,
          productId: maiz.id,
        );
        expect(updatedMaiz?.stockQty, 47);

        // Repetir mismo operationId es idempotente y no descuenta stock dos veces
        final duplicateReceipt = await salesRepo.confirmSaleOffline(
          companyId: companyId,
          storeId: storeId,
          userId: userId,
          items: [CartItem.fromProduct(maiz, quantity: 3)],
          notes: 'Cliente Doña Rosa',
          operationId: 'op-sale-0001',
        );
        expect(duplicateReceipt.sale.id, receipt.sale.id);
        final afterDup = await catalogRepo.getProductById(
          companyId: companyId,
          storeId: storeId,
          productId: maiz.id,
        );
        expect(afterDup?.stockQty, 47);

        // Cambiar precio del catálogo no altera la instantánea histórica
        await catalogRepo.updateProductOffline(
          companyId: companyId,
          storeId: storeId,
          productId: maiz.id,
          name: maiz.name,
          sku: maiz.sku,
          barcode: maiz.barcode,
          unit: maiz.unit,
          quantityScale: maiz.quantityScale,
          salePriceCents: 18000,
          costPriceCents: maiz.costPriceCents,
          minStockQty: maiz.minStockQty,
        );

        final savedSale = await salesRepo.getSaleById(
          companyId: companyId,
          storeId: storeId,
          saleId: receipt.sale.id,
        );
        expect(savedSale?.items.single.unitPriceCents, 15600);
        expect(savedSale?.items.single.subtotalCents, 46800);

        final outboxRows = await db.select(db.syncOutbox).get();
        expect(
          outboxRows.where((r) => r.entityType == 'sale_create').length,
          1,
        );
        final moveRows = await db.select(db.localStockMovements).get();
        final saleMoves = moveRows.where((m) => m.type == 'sale').toList();
        expect(saleMoves.length, 1);
        expect(saleMoves.single.quantityDelta, -3);
        expect(saleMoves.single.saleId, receipt.sale.id);
      },
    );

    test(
      'rechaza venta superior al stock o producto desactivado sin cambios parciales',
      () async {
        await catalogRepo.createProductOffline(
          companyId: companyId,
          storeId: storeId,
          name: 'Frijol 1kg',
          sku: 'FRJ-01',
          unit: 'kg',
          quantityScale: 1000,
          salePriceCents: 4200,
          initialStockQty: 2000,
        );
        await catalogRepo.createProductOffline(
          companyId: companyId,
          storeId: storeId,
          name: 'Azúcar 1kg',
          sku: 'AZU-01',
          unit: 'kg',
          quantityScale: 1000,
          salePriceCents: 3000,
          initialStockQty: 5000,
        );

        final products = await catalogRepo
            .watchProducts(companyId: companyId, storeId: storeId)
            .first;
        final frijol = products.firstWhere((p) => p.sku == 'FRJ-01');
        final azucar = products.firstWhere((p) => p.sku == 'AZU-01');

        // Carrito con azúcar válido + frijol excedido -> debe revertir todo
        await expectLater(
          () => salesRepo.confirmSaleOffline(
            companyId: companyId,
            storeId: storeId,
            userId: userId,
            items: [
              CartItem.fromProduct(azucar, quantity: 1000),
              CartItem.fromProduct(frijol, quantity: 3000),
            ],
          ),
          throwsA(isA<SaleValidationException>()),
        );

        final azucarAfter = await catalogRepo.getProductById(
          companyId: companyId,
          storeId: storeId,
          productId: azucar.id,
        );
        final frijolAfter = await catalogRepo.getProductById(
          companyId: companyId,
          storeId: storeId,
          productId: frijol.id,
        );
        expect(azucarAfter?.stockQty, 5000);
        expect(frijolAfter?.stockQty, 2000);
        expect(await db.select(db.localSales).get(), isEmpty);

        // Producto desactivado también se rechaza
        await catalogRepo.deactivateProductOffline(
          companyId: companyId,
          storeId: storeId,
          productId: azucar.id,
        );
        await expectLater(
          () => salesRepo.confirmSaleOffline(
            companyId: companyId,
            storeId: storeId,
            userId: userId,
            items: [CartItem.fromProduct(azucar, quantity: 1000)],
          ),
          throwsA(isA<SaleValidationException>()),
        );
      },
    );

    test('migra esquema Drift v1 a v2 preservando productos existentes',
        () async {
      final tempDir = await Directory.systemTemp.createTemp('vendo_v1_mig_');
      final dbFile = File('${tempDir.path}/vendo_v1.sqlite');
      try {
        // Crear base v1 manualmente sin columnas sale_id / sale_item_id ni tablas de ventas
        final rawExecutor = NativeDatabase(
          dbFile,
          setup: (rawDb) {
            rawDb.execute('''
              CREATE TABLE local_stores (
                id TEXT NOT NULL PRIMARY KEY,
                company_id TEXT NOT NULL,
                name TEXT NOT NULL,
                code TEXT NOT NULL,
                role TEXT NOT NULL,
                is_active INTEGER NOT NULL DEFAULT 1
              );
              CREATE TABLE local_categories (
                id TEXT NOT NULL PRIMARY KEY,
                company_id TEXT NOT NULL,
                store_id TEXT NOT NULL,
                name TEXT NOT NULL,
                version INTEGER NOT NULL DEFAULT 1,
                created_at INTEGER NOT NULL,
                updated_at INTEGER NOT NULL,
                deleted_at INTEGER
              );
              CREATE TABLE local_products (
                id TEXT NOT NULL PRIMARY KEY,
                company_id TEXT NOT NULL,
                store_id TEXT NOT NULL,
                category_id TEXT,
                name TEXT NOT NULL,
                sku TEXT NOT NULL,
                barcode TEXT,
                unit TEXT NOT NULL DEFAULT 'pieza',
                quantity_scale INTEGER NOT NULL DEFAULT 1,
                sale_price_cents INTEGER NOT NULL,
                cost_price_cents INTEGER,
                stock_qty INTEGER NOT NULL DEFAULT 0,
                min_stock_qty INTEGER,
                needs_stock_review INTEGER NOT NULL DEFAULT 0,
                is_active INTEGER NOT NULL DEFAULT 1,
                version INTEGER NOT NULL DEFAULT 1,
                created_at INTEGER NOT NULL,
                updated_at INTEGER NOT NULL
              );
              CREATE TABLE local_stock_movements (
                id TEXT NOT NULL PRIMARY KEY,
                company_id TEXT NOT NULL,
                store_id TEXT NOT NULL,
                product_id TEXT NOT NULL,
                type TEXT NOT NULL,
                quantity_delta INTEGER NOT NULL,
                reason TEXT,
                operation_id TEXT NOT NULL,
                created_at INTEGER NOT NULL
              );
              CREATE TABLE sync_outbox (
                operation_id TEXT NOT NULL PRIMARY KEY,
                company_id TEXT NOT NULL,
                store_id TEXT NOT NULL,
                entity_type TEXT NOT NULL,
                entity_id TEXT NOT NULL,
                payload_json TEXT NOT NULL,
                retry_count INTEGER NOT NULL DEFAULT 0,
                last_error TEXT,
                created_at INTEGER NOT NULL,
                synced_at INTEGER
              );
              CREATE TABLE sync_checkpoints (
                store_id TEXT NOT NULL PRIMARY KEY,
                company_id TEXT NOT NULL,
                last_pull_at INTEGER
              );
              PRAGMA user_version = 1;
            ''');
          },
        );

        final migratedDb = VendoDatabase(rawExecutor);
        await migratedDb.into(migratedDb.localProducts).insert(
              LocalProductsCompanion.insert(
                id: 'prod-v1',
                companyId: companyId,
                storeId: storeId,
                name: 'Producto Migrado',
                sku: 'MIG-01',
                salePriceCents: 2500,
                stockQty: const Value(10),
                createdAt: DateTime.utc(2026, 12, 1),
                updatedAt: DateTime.utc(2026, 12, 1),
              ),
            );
        final migratedRepo = SalesRepository(db: migratedDb);
        final prod = await CatalogRepository(
          db: migratedDb,
          syncApi: CatalogSyncApi(),
        ).getProductById(
          companyId: companyId,
          storeId: storeId,
          productId: 'prod-v1',
        );
        expect(prod, isNotNull);
        final receipt = await migratedRepo.confirmSaleOffline(
          companyId: companyId,
          storeId: storeId,
          userId: userId,
          items: [CartItem.fromProduct(prod!, quantity: 2)],
        );
        expect(receipt.sale.totalCents, 5000);
        await migratedDb.close();
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });
  });

  testWidgets(
    'NewSaleScreen permite buscar, ajustar cantidad, agregar nota y confirmar venta offline',
    (tester) async {
      final db = VendoDatabase(NativeDatabase.memory());

      const session = AuthSession(
        accessToken: 'test-token',
        refreshToken: 'test-refresh',
        user: UserProfile(
          id: '33333333-3333-4333-8333-333333333333',
          username: 'cajero',
          fullName: 'Cajero Prueba',
        ),
        company: CompanyProfile(
          id: '11111111-1111-4111-8111-111111111111',
          name: 'Tienda La Palma',
          slug: 'tienda-la-palma',
          role: 'owner',
        ),
        stores: [
          StoreAccess(
            id: '22222222-2222-4222-8222-222222222222',
            name: 'Matriz',
            code: 'MAT',
            role: 'manager',
          ),
        ],
        activeStoreId: '22222222-2222-4222-8222-222222222222',
      );

      final catalogRepo = CatalogRepository(db: db, syncApi: CatalogSyncApi());
      await tester.runAsync(() async {
        await catalogRepo.createProductOffline(
          companyId: session.company.id,
          storeId: session.activeStore!.id,
          name: 'Maíz Blanco',
          sku: 'MZ-100',
          unit: 'bulto',
          quantityScale: 1,
          salePriceCents: 15600,
          initialStockQty: 50,
        );
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            vendoDatabaseProvider.overrideWithValue(db),
            salesSearchResultsProvider.overrideWith(
              (ref) => Stream.value(const []),
            ),
            authControllerProvider.overrideWith(
              () => _TestAuthController(session),
            ),
          ],
          child: MaterialApp(
            theme: buildVendoLightTheme(),
            home: const NewSaleScreen(),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Carrito vacío'), findsOneWidget);

      // Buscar por SKU y presionar Enter
      await tester.enterText(
        find.widgetWithText(TextField, 'Nombre, SKU o código'),
        'MZ-100',
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();

      expect(find.text('Maíz Blanco'), findsOneWidget);
      expect(find.text('1 bulto'), findsOneWidget);

      // Aumentar a 3 bultos
      await tester.tap(find.byTooltip('Aumentar cantidad'));
      await tester.pump();
      await tester.tap(find.byTooltip('Aumentar cantidad'));
      await tester.pump();
      expect(find.text('3 bulto'), findsOneWidget);
      expect(find.textContaining('468.00'), findsWidgets);

      // Nota opcional y pago con $500 -> cambio $32.00
      final payment =
          find.widgetWithText(TextField, 'Pago con (MXN, opcional)');
      expect(payment, findsOneWidget);
      expect(find.widgetWithText(TextField, 'Nota opcional'), findsNothing);
      await tester.enterText(payment, '500');
      await tester.pump();
      expect(find.textContaining('32.00'), findsOneWidget);

      await tester.tap(find.byTooltip('Nota de venta'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Nota opcional'),
        'Pedido semanal',
      );
      await tester.pump();
      expect(find.textContaining('32.00'), findsWidgets);
      await tester.tap(find.widgetWithText(FilledButton, 'Listo'));
      await tester.pumpAndSettle();
      expect(find.textContaining('32.00'), findsOneWidget);

      // Confirmar venta
      await tester.tap(find.widgetWithText(FilledButton, 'Confirmar venta'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Venta registrada'), findsOneWidget);
      expect(find.textContaining('Folio: V-'), findsOneWidget);
      expect(find.text('Vendió: Cajero Prueba'), findsOneWidget);
      expect(find.textContaining('500.00'), findsOneWidget);
      expect(find.textContaining('32.00'), findsWidgets);

      await tester.tap(find.widgetWithText(FilledButton, 'Nueva venta'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Carrito vacío'), findsOneWidget);

      final updated = await tester.runAsync(() async {
        final row = await db.select(db.localProducts).getSingle();
        return catalogRepo.getProductById(
          companyId: session.company.id,
          storeId: session.activeStore!.id,
          productId: row.id,
        );
      });
      expect(updated?.stockQty, 47);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
      await tester.runAsync(db.close);
    },
  );

  test(
    'SalesCartController calcula cambio y rechaza pago recibido menor al total',
    () async {
      final db = VendoDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      const session = AuthSession(
        accessToken: 'test-token',
        refreshToken: 'test-refresh',
        user: UserProfile(
          id: '33333333-3333-4333-8333-333333333333',
          username: 'cajero',
          fullName: 'Cajero Prueba',
        ),
        company: CompanyProfile(
          id: '11111111-1111-4111-8111-111111111111',
          name: 'Tienda La Palma',
          slug: 'tienda-la-palma',
          role: 'owner',
        ),
        stores: [
          StoreAccess(
            id: '22222222-2222-4222-8222-222222222222',
            name: 'Matriz',
            code: 'MAT',
            role: 'manager',
          ),
        ],
        activeStoreId: '22222222-2222-4222-8222-222222222222',
      );

      final catalogRepo = CatalogRepository(db: db, syncApi: CatalogSyncApi());
      await catalogRepo.createProductOffline(
        companyId: session.company.id,
        storeId: session.activeStore!.id,
        name: 'Maíz Blanco',
        sku: 'MZ-100',
        unit: 'bulto',
        quantityScale: 1,
        salePriceCents: 15600,
        initialStockQty: 50,
      );
      final maiz = (await catalogRepo
              .watchProducts(
                companyId: session.company.id,
                storeId: session.activeStore!.id,
              )
              .first)
          .single;

      final container = ProviderContainer(
        overrides: [
          vendoDatabaseProvider.overrideWithValue(db),
          authControllerProvider.overrideWith(
            () => _TestAuthController(session),
          ),
        ],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(salesCartControllerProvider.notifier);
      expect(ctrl.addProduct(maiz), isTrue);
      ctrl.setPaidInput('100');
      expect(container.read(salesCartControllerProvider).changeCents, -5600);
      expect(await ctrl.confirmSale(), isNull);
      expect(
        container.read(salesCartControllerProvider).errorMessage,
        contains('menor al total'),
      );

      ctrl.setPaidInput('200');
      expect(container.read(salesCartControllerProvider).changeCents, 4400);
      final receipt = await ctrl.confirmSale();
      expect(receipt, isNotNull);
      expect(receipt?.sale.createdByUserName, 'Cajero Prueba');
      expect(receipt?.amountPaidCents, 20000);
      expect(receipt?.changeCents, 4400);
    },
  );

  testWidgets(
    'SalesHistoryScreen y SaleDetailScreen muestran el usuario que realizó cada venta',
    (tester) async {
      final db = VendoDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      const session = AuthSession(
        accessToken: 'test-token',
        refreshToken: 'test-refresh',
        user: UserProfile(
          id: '33333333-3333-4333-8333-333333333333',
          username: 'cajero',
          fullName: 'Cajero Prueba',
        ),
        company: CompanyProfile(
          id: '11111111-1111-4111-8111-111111111111',
          name: 'Tienda La Palma',
          slug: 'tienda-la-palma',
          role: 'owner',
        ),
        stores: [
          StoreAccess(
            id: '22222222-2222-4222-8222-222222222222',
            name: 'Matriz',
            code: 'MAT',
            role: 'manager',
          ),
        ],
        activeStoreId: '22222222-2222-4222-8222-222222222222',
      );

      final nowUtc = DateTime.now().toUtc();
      final nowIso = nowUtc.toIso8601String();
      final yesterdayIso =
          nowUtc.subtract(const Duration(days: 1)).toIso8601String();
      await tester.runAsync(() async {
        await SalesRepository(db: db).restoreSyncedSales(
          companyId: session.company.id,
          storeId: session.activeStore!.id,
          sales: [
            {
              'id': '44444444-4444-4444-8444-444444444441',
              'company_id': session.company.id,
              'store_id': session.activeStore!.id,
              'created_by_user_id': '99999999-9999-4999-8999-999999999999',
              'created_by_user_name': 'María López',
              'folio': 'V-20261205-MARIA1',
              'status': 'completed',
              'payment_method': 'cash',
              'total_cents': 15600,
              'notes': null,
              'cancellation_reason': null,
              'operation_id': 'op-maria-1',
              'created_at': nowIso,
              'cancelled_at': null,
              'synced_at': nowIso,
              'items': [
                {
                  'id': '66666666-6666-4666-8666-666666666661',
                  'company_id': session.company.id,
                  'store_id': session.activeStore!.id,
                  'sale_id': '44444444-4444-4444-8444-444444444441',
                  'product_id': '77777777-7777-4777-8777-777777777771',
                  'product_name_snapshot': 'Maíz Blanco',
                  'sku_snapshot': 'MZ-100',
                  'unit_snapshot': 'bulto',
                  'quantity': 1,
                  'quantity_scale': 1,
                  'unit_price_cents': 15600,
                  'unit_cost_cents': null,
                  'subtotal_cents': 15600,
                }
              ],
              'later_notes': [],
            },
            {
              'id': '44444444-4444-4444-8444-444444444442',
              'company_id': session.company.id,
              'store_id': session.activeStore!.id,
              'created_by_user_id': '33333333-3333-4333-8333-333333333333',
              'created_by_user_name': 'Cajero Prueba',
              'folio': 'V-20261205-CARD01',
              'status': 'completed',
              'payment_method': 'card',
              'total_cents': 24000,
              'notes': null,
              'cancellation_reason': null,
              'operation_id': 'op-card-1',
              'created_at': nowIso,
              'cancelled_at': null,
              'synced_at': nowIso,
              'items': [
                {
                  'id': '66666666-6666-4666-8666-666666666662',
                  'company_id': session.company.id,
                  'store_id': session.activeStore!.id,
                  'sale_id': '44444444-4444-4444-8444-444444444442',
                  'product_id': '77777777-7777-4777-8777-777777777771',
                  'product_name_snapshot': 'Maíz Blanco',
                  'sku_snapshot': 'MZ-100',
                  'unit_snapshot': 'bulto',
                  'quantity': 1,
                  'quantity_scale': 1,
                  'unit_price_cents': 24000,
                  'unit_cost_cents': null,
                  'subtotal_cents': 24000,
                }
              ],
              'later_notes': [],
            },
            {
              'id': '44444444-4444-4444-8444-444444444443',
              'company_id': session.company.id,
              'store_id': session.activeStore!.id,
              'created_by_user_id': '33333333-3333-4333-8333-333333333333',
              'created_by_user_name': 'Cajero Prueba',
              'folio': 'V-20261204-YEST01',
              'status': 'completed',
              'payment_method': 'cash',
              'total_cents': 5000,
              'notes': null,
              'cancellation_reason': null,
              'operation_id': 'op-yest-1',
              'created_at': yesterdayIso,
              'cancelled_at': null,
              'synced_at': yesterdayIso,
              'items': [
                {
                  'id': '66666666-6666-4666-8666-666666666663',
                  'company_id': session.company.id,
                  'store_id': session.activeStore!.id,
                  'sale_id': '44444444-4444-4444-8444-444444444443',
                  'product_id': '77777777-7777-4777-8777-777777777771',
                  'product_name_snapshot': 'Maíz Blanco',
                  'sku_snapshot': 'MZ-100',
                  'unit_snapshot': 'bulto',
                  'quantity': 1,
                  'quantity_scale': 1,
                  'unit_price_cents': 5000,
                  'unit_cost_cents': null,
                  'subtotal_cents': 5000,
                }
              ],
              'later_notes': [],
            },
          ],
        );
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            vendoDatabaseProvider.overrideWithValue(db),
            authControllerProvider.overrideWith(
              () => _TestAuthController(session),
            ),
          ],
          child: MaterialApp(
            theme: buildVendoLightTheme(),
            home: const SalesHistoryScreen(),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Hoy · '), findsOneWidget);
      expect(find.text('V-20261205-MARIA1'), findsOneWidget);
      expect(find.text('V-20261205-CARD01'), findsOneWidget);
      expect(find.text('V-20261204-YEST01'), findsNothing);
      expect(find.text('Vendió: María López'), findsOneWidget);
      expect(find.text('Ingreso efectivo'), findsOneWidget);
      expect(find.text('Ingreso tarjeta'), findsOneWidget);
      expect(find.text('Total'), findsOneWidget);
      expect(find.text('\$156.00'), findsWidgets);
      expect(find.text('\$240.00'), findsWidgets);
      expect(find.text('\$396.00'), findsOneWidget);

      await tester.tap(find.text('Tarjeta').first);
      await tester.pumpAndSettle();
      expect(find.text('V-20261205-CARD01'), findsOneWidget);
      expect(find.text('V-20261205-MARIA1'), findsNothing);

      await tester.tap(find.text('Efectivo').first);
      await tester.pumpAndSettle();
      expect(find.text('V-20261205-MARIA1'), findsOneWidget);
      expect(find.text('V-20261205-CARD01'), findsNothing);

      await tester.tap(find.text('Todos').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Hoy · '), findsOneWidget);
      expect(find.text('V-20261205-MARIA1'), findsOneWidget);
      expect(find.text('V-20261205-CARD01'), findsOneWidget);
      expect(find.text('V-20261204-YEST01'), findsNothing);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            vendoDatabaseProvider.overrideWithValue(db),
            authControllerProvider.overrideWith(
              () => _TestAuthController(session),
            ),
          ],
          child: MaterialApp(
            theme: buildVendoLightTheme(),
            home: const SaleDetailScreen(
              saleId: '44444444-4444-4444-8444-444444444442',
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      expect(find.text('V-20261205-CARD01'), findsOneWidget);
      expect(find.text('Vendió: Cajero Prueba'), findsOneWidget);
      expect(find.text('Pago: Tarjeta'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
      await tester.runAsync(db.close);
    },
  );

  testWidgets(
    'NewSaleScreen permite marcar la venta con tarjeta y la registra como card',
    (tester) async {
      final db = VendoDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      const session = AuthSession(
        accessToken: 'test-token',
        refreshToken: 'test-refresh',
        user: UserProfile(
          id: '33333333-3333-4333-8333-333333333333',
          username: 'cajero',
          fullName: 'Cajero Prueba',
        ),
        company: CompanyProfile(
          id: '11111111-1111-4111-8111-111111111111',
          name: 'Tienda La Palma',
          slug: 'tienda-la-palma',
          role: 'owner',
        ),
        stores: [
          StoreAccess(
            id: '22222222-2222-4222-8222-222222222222',
            name: 'Matriz',
            code: 'MAT',
            role: 'manager',
          ),
        ],
        activeStoreId: '22222222-2222-4222-8222-222222222222',
      );

      final catalogRepo = CatalogRepository(db: db, syncApi: CatalogSyncApi());
      await tester.runAsync(() async {
        await catalogRepo.createProductOffline(
          companyId: session.company.id,
          storeId: session.activeStore!.id,
          name: 'Maíz Blanco',
          sku: 'MZ-100',
          unit: 'bulto',
          quantityScale: 1,
          salePriceCents: 15600,
          initialStockQty: 50,
        );
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            vendoDatabaseProvider.overrideWithValue(db),
            salesSearchResultsProvider.overrideWith(
              (ref) => Stream.value(const []),
            ),
            authControllerProvider.overrideWith(
              () => _TestAuthController(session),
            ),
          ],
          child: MaterialApp(
            theme: buildVendoLightTheme(),
            home: const NewSaleScreen(),
          ),
        ),
      );
      await tester.pump();

      await tester.enterText(
        find.widgetWithText(TextField, 'Nombre, SKU o código'),
        'MZ-100',
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();

      expect(
        find.widgetWithText(TextField, 'Pago con (MXN, opcional)'),
        findsOneWidget,
      );
      await tester.tap(find.byType(Switch));
      await tester.pump();
      expect(
        find.widgetWithText(TextField, 'Pago con (MXN, opcional)'),
        findsNothing,
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Confirmar venta'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Venta registrada'), findsOneWidget);
      expect(find.text('Pago: Tarjeta'), findsOneWidget);

      final saved = await tester.runAsync(
        () => db.select(db.localSales).getSingle(),
      );
      expect(saved?.paymentMethod, 'card');

      await tester.tap(find.widgetWithText(FilledButton, 'Nueva venta'));
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
      await tester.runAsync(db.close);
    },
  );

  test(
    'Favoritos de Venta rápida se ordenan conforme se aplican en ventas',
    () async {
      final db = VendoDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      const companyId = '11111111-1111-4111-8111-111111111111';
      const storeId = '22222222-2222-4222-8222-222222222222';
      const userId = '33333333-3333-4333-8333-333333333333';

      final catalogRepo = CatalogRepository(db: db, syncApi: CatalogSyncApi());
      final salesRepo = SalesRepository(db: db);

      final chicleId = await catalogRepo.createProductOffline(
        companyId: companyId,
        storeId: storeId,
        name: 'Chicle',
        sku: 'CH-1',
        unit: 'pieza',
        quantityScale: 1,
        salePriceCents: 100,
        initialStockQty: 50,
      );
      final mazapanId = await catalogRepo.createProductOffline(
        companyId: companyId,
        storeId: storeId,
        name: 'Mazapán',
        sku: 'MZ-1',
        unit: 'pieza',
        quantityScale: 1,
        salePriceCents: 500,
        initialStockQty: 50,
      );
      final paletaId = await catalogRepo.createProductOffline(
        companyId: companyId,
        storeId: storeId,
        name: 'Paleta',
        sku: 'PL-1',
        unit: 'pieza',
        quantityScale: 1,
        salePriceCents: 300,
        initialStockQty: 50,
      );

      await salesRepo.setQuickSaleFavorite(
        companyId: companyId,
        storeId: storeId,
        userId: userId,
        productId: chicleId,
        isFavorite: true,
      );
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await salesRepo.setQuickSaleFavorite(
        companyId: companyId,
        storeId: storeId,
        userId: userId,
        productId: mazapanId,
        isFavorite: true,
      );
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await salesRepo.setQuickSaleFavorite(
        companyId: companyId,
        storeId: storeId,
        userId: userId,
        productId: paletaId,
        isFavorite: true,
      );

      final initialItems = await salesRepo
          .watchQuickSaleProducts(
            companyId: companyId,
            storeId: storeId,
            userId: userId,
          )
          .first;
      expect(
        sortQuickSaleProducts(initialItems, favoritesOnly: true)
            .map((e) => e.product.name)
            .toList(),
        ['Chicle', 'Mazapán', 'Paleta'],
      );

      final paleta = (await catalogRepo.getProductById(
        companyId: companyId,
        storeId: storeId,
        productId: paletaId,
      ))!;
      final mazapan = (await catalogRepo.getProductById(
        companyId: companyId,
        storeId: storeId,
        productId: mazapanId,
      ))!;

      await salesRepo.confirmSaleOffline(
        companyId: companyId,
        storeId: storeId,
        userId: userId,
        items: [CartItem.fromProduct(paleta, quantity: 1)],
      );
      await salesRepo.confirmSaleOffline(
        companyId: companyId,
        storeId: storeId,
        userId: userId,
        items: [CartItem.fromProduct(paleta, quantity: 1)],
      );
      await salesRepo.confirmSaleOffline(
        companyId: companyId,
        storeId: storeId,
        userId: userId,
        items: [CartItem.fromProduct(mazapan, quantity: 1)],
      );

      final afterSales = await salesRepo
          .watchQuickSaleProducts(
            companyId: companyId,
            storeId: storeId,
            userId: userId,
          )
          .first;
      expect(
        sortQuickSaleProducts(afterSales, favoritesOnly: true)
            .map((e) => e.product.name)
            .toList(),
        ['Paleta', 'Mazapán', 'Chicle'],
      );
    },
  );

  testWidgets(
    'NewSaleScreen abre popup de Venta rápida junto a Escanear y Almacén permite crear secciones',
    (tester) async {
      final db = VendoDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      const session = AuthSession(
        accessToken: 'test-token',
        refreshToken: 'test-refresh',
        user: UserProfile(
          id: '33333333-3333-4333-8333-333333333333',
          username: 'cajero',
          fullName: 'Cajero Prueba',
        ),
        company: CompanyProfile(
          id: '11111111-1111-4111-8111-111111111111',
          name: 'Tienda La Palma',
          slug: 'tienda-la-palma',
          role: 'owner',
        ),
        stores: [
          StoreAccess(
            id: '22222222-2222-4222-8222-222222222222',
            name: 'Matriz',
            code: 'MAT',
            role: 'manager',
          ),
        ],
        activeStoreId: '22222222-2222-4222-8222-222222222222',
      );

      final catalogRepo = CatalogRepository(db: db, syncApi: CatalogSyncApi());
      final salesRepo = SalesRepository(db: db);
      await tester.runAsync(() async {
        final medId = await catalogRepo.createProductOffline(
          companyId: session.company.id,
          storeId: session.activeStore!.id,
          name: 'Paracetamol suelto',
          sku: 'MED-1',
          unit: 'pieza',
          quantityScale: 1,
          salePriceCents: 800,
          initialStockQty: 20,
        );
        await catalogRepo.createProductOffline(
          companyId: session.company.id,
          storeId: session.activeStore!.id,
          name: 'Refresco 600ml',
          sku: 'REF-600',
          barcode: '7501055300099',
          unit: 'pieza',
          quantityScale: 1,
          salePriceCents: 1800,
          initialStockQty: 20,
        );
        final medSec = await salesRepo.createQuickSaleSection(
          companyId: session.company.id,
          storeId: session.activeStore!.id,
          name: 'Medicina',
        );
        await salesRepo.setQuickSaleProductSection(
          companyId: session.company.id,
          storeId: session.activeStore!.id,
          productId: medId,
          sectionId: medSec.id,
        );
      });

      // 1. En Almacén ya no aparece el botón Venta rápida
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            vendoDatabaseProvider.overrideWithValue(db),
            authControllerProvider.overrideWith(
              () => _TestAuthController(session),
            ),
          ],
          child: MaterialApp(
            theme: buildVendoLightTheme(),
            home: const CatalogScreen(),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Venta rápida'), findsNothing);

      // 2. En Nueva venta, el botón Venta rápida junto a Escanear abre un modal
      //    y al tocar un producto se cierra automáticamente regresando al carrito
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            vendoDatabaseProvider.overrideWithValue(db),
            salesSearchResultsProvider.overrideWith(
              (ref) => Stream.value(const []),
            ),
            authControllerProvider.overrideWith(
              () => _TestAuthController(session),
            ),
          ],
          child: MaterialApp(
            theme: buildVendoLightTheme(),
            home: const NewSaleScreen(),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Carrito vacío'), findsOneWidget);
      expect(find.byTooltip('Escanear'), findsOneWidget);
      expect(find.byTooltip('Venta rápida'), findsOneWidget);
      expect(find.text('Escanear'), findsNothing);
      expect(find.text('Venta rápida'), findsNothing);

      await tester.tap(find.byTooltip('Venta rápida'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('Aún no tienes favoritos'), findsOneWidget);
      expect(find.text('Medicina'), findsOneWidget);

      await tester.ensureVisible(find.text('Medicina'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Medicina'));
      await tester.pumpAndSettle();
      expect(find.text('Paracetamol suelto'), findsOneWidget);
      expect(find.text('Refresco 600ml'), findsNothing);

      await tester.longPress(find.text('Paracetamol suelto'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Favoritos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Favoritos'));
      await tester.pumpAndSettle();
      expect(find.text('Paracetamol suelto'), findsOneWidget);

      await tester.tap(find.text('Paracetamol suelto'));
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsNothing);
      expect(find.text('Carrito vacío'), findsNothing);
      expect(find.text('Paracetamol suelto'), findsOneWidget);
      expect(find.textContaining('8.00'), findsWidgets);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
      await tester.runAsync(db.close);
    },
  );

  testWidgets(
    'ProductFormScreen incluye sección Venta rápida para configurar producto y sección al darlo de alta',
    (tester) async {
      final db = VendoDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      const session = AuthSession(
        accessToken: 'test-token',
        refreshToken: 'test-refresh',
        user: UserProfile(
          id: '33333333-3333-4333-8333-333333333333',
          username: 'cajero',
          fullName: 'Cajero Prueba',
        ),
        company: CompanyProfile(
          id: '11111111-1111-4111-8111-111111111111',
          name: 'Tienda La Palma',
          slug: 'tienda-la-palma',
          role: 'owner',
        ),
        stores: [
          StoreAccess(
            id: '22222222-2222-4222-8222-222222222222',
            name: 'Matriz',
            code: 'MAT',
            role: 'manager',
          ),
        ],
        activeStoreId: '22222222-2222-4222-8222-222222222222',
      );

      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, _) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => context.push('/product/new'),
                  child: const Text('Ir a nuevo producto'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/product/new',
            builder: (_, __) => const ProductFormScreen(),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            vendoDatabaseProvider.overrideWithValue(db),
            authControllerProvider.overrideWith(
              () => _TestAuthController(session),
            ),
          ],
          child: MaterialApp.router(
            theme: buildVendoLightTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ir a nuevo producto'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nombre *'),
        'Palomitas Piro',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Código interno (SKU) *'),
        'PIR-01',
      );

      final quickSectionHeader = find.text('Venta rápida');
      await tester.ensureVisible(quickSectionHeader);
      await tester.pumpAndSettle();
      expect(quickSectionHeader, findsOneWidget);
      expect(find.text('Configurar como venta rápida'), findsOneWidget);

      await tester.tap(find.text('Configurar como venta rápida'));
      await tester.pumpAndSettle();

      expect(find.text('Sección de venta rápida'), findsOneWidget);
      expect(find.text('Favorito en Venta rápida'), findsOneWidget);

      await tester.ensureVisible(find.text('Nueva'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nueva'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Nombre de la sección'),
        'Pirotecnia',
      );
      await tester.tap(find.text('Crear sección'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pirotecnia'), findsOneWidget);

      await tester.ensureVisible(find.text('Favorito en Venta rápida'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Favorito en Venta rápida'));
      await tester.pumpAndSettle();

      final salePriceField =
          find.widgetWithText(TextFormField, 'Precio de venta (MXN) *');
      await tester.ensureVisible(salePriceField);
      await tester.pumpAndSettle();
      await tester.enterText(salePriceField, '15.00');

      final saveButton = find.widgetWithText(FilledButton, 'Guardar producto');
      await tester.ensureVisible(saveButton);
      await tester.pumpAndSettle();
      await tester.tap(saveButton);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ir a nuevo producto'), findsOneWidget);

      final salesRepo = SalesRepository(db: db);
      final quickItems = await tester.runAsync(
        () => salesRepo
            .watchQuickSaleProducts(
              companyId: session.company.id,
              storeId: session.activeStore!.id,
              userId: session.user.id,
            )
            .first,
      );
      final saved =
          quickItems!.singleWhere((e) => e.product.name == 'Palomitas Piro');
      expect(saved.isQuickSale, isTrue);
      expect(saved.isFavorite, isTrue);
      expect(saved.sectionId, isNotNull);
      expect(
        sortQuickSaleProducts(quickItems,
                favoritesOnly: false, quickSaleOnly: true)
            .map((e) => e.product.name)
            .toList(),
        ['Palomitas Piro'],
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
      await tester.runAsync(db.close);
    },
  );

  test(
    'watchProducts y watchQuickSaleProducts filtran y paginan en SQLite con limit',
    () async {
      final db = VendoDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final catalogRepo = CatalogRepository(db: db, syncApi: CatalogSyncApi());
      final salesRepo = SalesRepository(db: db);

      const companyId = '11111111-1111-4111-8111-111111111111';
      const storeId = '22222222-2222-4222-8222-222222222222';
      const userId = '33333333-3333-4333-8333-333333333333';

      for (var i = 1; i <= 95; i++) {
        final padded = i.toString().padLeft(3, '0');
        final id = await catalogRepo.createProductOffline(
          companyId: companyId,
          storeId: storeId,
          name: 'Producto $padded',
          sku: 'SKU-$padded',
          barcode: i.isEven ? '750000000$padded' : null,
          unit: 'pieza',
          quantityScale: 1,
          salePriceCents: 1000,
          initialStockQty: 5,
        );
        if (i == 90) {
          await salesRepo.setQuickSaleFavorite(
            companyId: companyId,
            storeId: storeId,
            userId: userId,
            productId: id,
            isFavorite: true,
          );
        }
      }

      final catPage1 = await catalogRepo
          .watchProducts(companyId: companyId, storeId: storeId, limit: 41)
          .first;
      expect(catPage1.length, 41);
      expect(catPage1.first.name, 'Producto 001');

      final catSearch = await catalogRepo
          .watchProducts(
            companyId: companyId,
            storeId: storeId,
            query: '095',
            limit: 10,
          )
          .first;
      expect(catSearch.map((p) => p.name).toList(), ['Producto 095']);

      final quickManagerPage1 = await salesRepo
          .watchQuickSaleProducts(
            companyId: companyId,
            storeId: storeId,
            userId: userId,
            sortMode: 'manager',
            limit: 40,
          )
          .first;
      expect(quickManagerPage1.length, 40);
      expect(quickManagerPage1.first.product.name, 'Producto 090');
      expect(quickManagerPage1[1].product.name, 'Producto 001');

      final noBarcodeOnly = await salesRepo
          .watchQuickSaleProducts(
            companyId: companyId,
            storeId: storeId,
            userId: userId,
            filter: 'no_barcode',
            sortMode: 'manager',
            limit: 50,
          )
          .first;
      expect(noBarcodeOnly.length, 48);
      expect(noBarcodeOnly.every((e) => e.hasNoBarcode), isTrue);
    },
  );

  testWidgets(
    'Secciones y Venta rápida usa nuevo diseño y carga más productos al hacer scroll',
    (tester) async {
      final db = VendoDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      const session = AuthSession(
        accessToken: 'test-token',
        refreshToken: 'test-refresh',
        user: UserProfile(
          id: '33333333-3333-4333-8333-333333333333',
          username: 'cajero',
          fullName: 'Cajero Prueba',
        ),
        company: CompanyProfile(
          id: '11111111-1111-4111-8111-111111111111',
          name: 'Tienda La Palma',
          slug: 'tienda-la-palma',
          role: 'owner',
        ),
        stores: [
          StoreAccess(
            id: '22222222-2222-4222-8222-222222222222',
            name: 'Matriz',
            code: 'MAT',
            role: 'manager',
          ),
        ],
        activeStoreId: '22222222-2222-4222-8222-222222222222',
      );

      final catalogRepo = CatalogRepository(db: db, syncApi: CatalogSyncApi());
      final salesRepo = SalesRepository(db: db);
      await tester.runAsync(() async {
        final sweets = await salesRepo.createQuickSaleSection(
          companyId: session.company.id,
          storeId: session.activeStore!.id,
          name: 'Dulces',
        );
        for (var i = 1; i <= 65; i++) {
          final padded = i.toString().padLeft(3, '0');
          final id = await catalogRepo.createProductOffline(
            companyId: session.company.id,
            storeId: session.activeStore!.id,
            name: 'Artículo $padded',
            sku: 'ART-$padded',
            unit: 'pieza',
            quantityScale: 1,
            salePriceCents: 1000,
            initialStockQty: 10,
          );
          if (i == 1) {
            await salesRepo.setQuickSaleProductSection(
              companyId: session.company.id,
              storeId: session.activeStore!.id,
              productId: id,
              sectionId: sweets.id,
            );
          }
        }
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            vendoDatabaseProvider.overrideWithValue(db),
            salesSearchResultsProvider.overrideWith(
              (ref) => Stream.value(const []),
            ),
            authControllerProvider.overrideWith(
              () => _TestAuthController(session),
            ),
          ],
          child: MaterialApp(
            theme: buildVendoLightTheme(),
            home: const NewSaleScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Venta rápida'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Secciones'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      final managerSheet = find.byType(BottomSheet);
      expect(
        find.descendant(
          of: managerSheet,
          matching: find.text('Secciones y Venta rápida'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: managerSheet,
          matching: find.text('Secciones de venta rápida'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: managerSheet,
          matching: find.text('Nueva sección'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: managerSheet, matching: find.text('Todos')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: managerSheet,
          matching: find.text('En venta rápida'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: managerSheet, matching: find.text('Sin código')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: managerSheet,
          matching: find.text('Artículo 001'),
        ),
        findsOneWidget,
      );

      final managerList = find.byType(ListView).last;
      await tester.drag(managerList, const Offset(0, -2500));
      await tester.pump();
      await tester.drag(managerList, const Offset(0, -2500));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Artículo 055'),
        300,
        scrollable: find.descendant(
          of: managerList,
          matching: find.byType(Scrollable),
        ),
      );
      expect(find.text('Artículo 055'), findsOneWidget);

      // Crear una nueva sección usando el selector visual de emojis (Opción A)
      await tester.tap(
        find.descendant(
          of: managerSheet,
          matching: find.text('Nueva sección'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Elegir emoji'));
      await tester.pumpAndSettle();
      expect(find.text('Elegir emoji'), findsOneWidget);
      await tester.ensureVisible(find.text('🧋'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('🧋'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Nombre de la sección'),
        'Bebidas',
      );
      await tester.tap(find.text('Crear sección'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: managerSheet, matching: find.text('🧋')),
        findsWidgets,
      );
      expect(
        find.descendant(of: managerSheet, matching: find.text('Bebidas')),
        findsWidgets,
      );

      await tester.tap(
        find.descendant(
          of: managerSheet,
          matching: find.byTooltip('Ver todas las secciones'),
        ),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      final allManagerDialog = find.byType(Dialog).last;
      expect(find.text('Todas las secciones'), findsOneWidget);
      expect(
        find.descendant(
          of: allManagerDialog,
          matching: find.text('1 producto'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: allManagerDialog,
          matching: find.text('0 productos'),
        ),
        findsOneWidget,
      );
      await tester.tap(
        find.descendant(
          of: allManagerDialog,
          matching: find.text('Dulces'),
        ),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Artículo 001'), findsOneWidget);

      await tester.tap(
        find.descendant(of: managerSheet, matching: find.byTooltip('Cerrar')),
      );
      await tester.pumpAndSettle();

      // En el modal de Venta rápida también muestra cards con emoji y cantidad
      final pickerDialog = find.byType(Dialog);
      expect(
        find.descendant(
          of: pickerDialog,
          matching: find.byTooltip('Ver todas las secciones'),
        ),
        findsOneWidget,
      );
      await tester.tap(
        find.descendant(
          of: pickerDialog,
          matching: find.byTooltip('Ver todas las secciones'),
        ),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      final allPickerDialog = find.byType(Dialog).last;
      expect(find.text('Todas las secciones'), findsOneWidget);
      expect(
        find.descendant(
          of: allPickerDialog,
          matching: find.text('🧋'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: allPickerDialog,
          matching: find.text('1 producto'),
        ),
        findsWidgets,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
      await tester.runAsync(db.close);
    },
  );

  testWidgets(
    'CatalogScreen muestra tarjetas Todos, Agotados y Por agotarse y filtra productos',
    (tester) async {
      final db = VendoDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      const session = AuthSession(
        accessToken: 'test-token',
        refreshToken: 'test-refresh',
        user: UserProfile(
          id: '33333333-3333-4333-8333-333333333333',
          username: 'cajero',
          fullName: 'Cajero Prueba',
        ),
        company: CompanyProfile(
          id: '11111111-1111-4111-8111-111111111111',
          name: 'Tienda La Palma',
          slug: 'tienda-la-palma',
          role: 'owner',
        ),
        stores: [
          StoreAccess(
            id: '22222222-2222-4222-8222-222222222222',
            name: 'Matriz',
            code: 'MAT',
            role: 'manager',
          ),
        ],
        activeStoreId: '22222222-2222-4222-8222-222222222222',
      );

      final catalogRepo = CatalogRepository(db: db, syncApi: CatalogSyncApi());
      await tester.runAsync(() async {
        await catalogRepo.createProductOffline(
          companyId: session.company.id,
          storeId: session.activeStore!.id,
          name: 'Café Bienestar',
          sku: 'CB-250',
          unit: 'pieza',
          quantityScale: 1,
          salePriceCents: 12000,
          initialStockQty: 0,
          minStockQty: 5,
        );
        await catalogRepo.createProductOffline(
          companyId: session.company.id,
          storeId: session.activeStore!.id,
          name: 'Coca cola',
          sku: 'CC-600',
          unit: 'pieza',
          quantityScale: 1,
          salePriceCents: 2500,
          initialStockQty: 3,
          minStockQty: 5,
        );
        await catalogRepo.createProductOffline(
          companyId: session.company.id,
          storeId: session.activeStore!.id,
          name: 'Chispita Bolsa',
          sku: 'CB-01',
          unit: 'pieza',
          quantityScale: 1,
          salePriceCents: 1000,
          initialStockQty: 15,
          minStockQty: 5,
        );
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            vendoDatabaseProvider.overrideWithValue(db),
            authControllerProvider.overrideWith(
              () => _TestAuthController(session),
            ),
          ],
          child: MaterialApp(
            theme: buildVendoLightTheme(),
            home: const CatalogScreen(),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Todos'), findsOneWidget);
      expect(find.text('Agotados'), findsOneWidget);
      expect(find.text('Por agotarse'), findsWidgets);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('1'), findsNWidgets(2));
      expect(find.text('Agotado'), findsOneWidget);
      expect(find.text('Disponible'), findsOneWidget);
      expect(find.text('Café Bienestar'), findsOneWidget);
      expect(find.text('Coca cola'), findsOneWidget);
      expect(find.text('Chispita Bolsa'), findsOneWidget);

      await tester.tap(find.text('Agotados'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Café Bienestar'), findsOneWidget);
      expect(find.text('Coca cola'), findsNothing);
      expect(find.text('Chispita Bolsa'), findsNothing);

      await tester.tap(find.text('Por agotarse').first);
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Coca cola'), findsOneWidget);
      expect(find.text('Café Bienestar'), findsNothing);
      expect(find.text('Chispita Bolsa'), findsNothing);

      await tester.tap(find.text('Todos'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Café Bienestar'), findsOneWidget);
      expect(find.text('Coca cola'), findsOneWidget);
      expect(find.text('Chispita Bolsa'), findsOneWidget);

      final quickSaleBtn = find.byTooltip('Secciones y Venta rápida');
      expect(find.byTooltip('Gestionar categorías'), findsOneWidget);
      expect(quickSaleBtn, findsOneWidget);
      await tester.tap(quickSaleBtn);
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Secciones y Venta rápida'), findsOneWidget);
      await tester.tap(find.byTooltip('Cerrar'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
      await tester.runAsync(db.close);
    },
  );

  test(
    'Favoritos de Venta rápida se aíslan por usuario mientras secciones y productos son compartidos',
    () async {
      final db = VendoDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final catalogRepo = CatalogRepository(db: db, syncApi: CatalogSyncApi());
      final salesRepo = SalesRepository(db: db);

      const companyId = '11111111-1111-4111-8111-111111111111';
      const storeId = '22222222-2222-4222-8222-222222222222';
      const userA = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
      const userB = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';

      final dulces = await salesRepo.createQuickSaleSection(
        companyId: companyId,
        storeId: storeId,
        name: 'Dulces',
        iconEmoji: '🍬',
      );
      final chicleId = await catalogRepo.createProductOffline(
        companyId: companyId,
        storeId: storeId,
        name: 'Chicle',
        sku: 'CH-1',
        unit: 'pieza',
        quantityScale: 1,
        salePriceCents: 100,
        initialStockQty: 20,
      );
      final mazapanId = await catalogRepo.createProductOffline(
        companyId: companyId,
        storeId: storeId,
        name: 'Mazapán',
        sku: 'MZ-1',
        unit: 'pieza',
        quantityScale: 1,
        salePriceCents: 500,
        initialStockQty: 20,
      );

      await salesRepo.setQuickSaleProductSection(
        companyId: companyId,
        storeId: storeId,
        productId: chicleId,
        sectionId: dulces.id,
      );
      await salesRepo.setQuickSaleEnabled(
        companyId: companyId,
        storeId: storeId,
        productId: mazapanId,
        isQuickSale: true,
      );

      expect(
        await salesRepo.toggleQuickSaleFavorite(
          companyId: companyId,
          storeId: storeId,
          userId: userA,
          productId: chicleId,
        ),
        isTrue,
      );
      expect(
        await salesRepo.toggleQuickSaleFavorite(
          companyId: companyId,
          storeId: storeId,
          userId: userB,
          productId: mazapanId,
        ),
        isTrue,
      );

      final favsA = await salesRepo
          .watchQuickSaleProducts(
            companyId: companyId,
            storeId: storeId,
            userId: userA,
            filter: 'favorites',
          )
          .first;
      final favsB = await salesRepo
          .watchQuickSaleProducts(
            companyId: companyId,
            storeId: storeId,
            userId: userB,
            filter: 'favorites',
          )
          .first;
      expect(favsA.map((e) => e.product.name).toList(), ['Chicle']);
      expect(favsB.map((e) => e.product.name).toList(), ['Mazapán']);

      final countsA = await salesRepo
          .watchQuickSaleFilterCounts(
            companyId: companyId,
            storeId: storeId,
            userId: userA,
          )
          .first;
      final countsB = await salesRepo
          .watchQuickSaleFilterCounts(
            companyId: companyId,
            storeId: storeId,
            userId: userB,
          )
          .first;
      expect(countsA.favoritesCount, 1);
      expect(countsA.configuredCount, 2);
      expect(countsA.bySectionId[dulces.id], 1);
      expect(countsB.favoritesCount, 1);
      expect(countsB.configuredCount, 2);
      expect(countsB.bySectionId[dulces.id], 1);

      final queueA = await catalogRepo
          .watchSyncQueue(
            companyId: companyId,
            storeId: storeId,
            userId: userA,
          )
          .first;
      final queueB = await catalogRepo
          .watchSyncQueue(
            companyId: companyId,
            storeId: storeId,
            userId: userB,
          )
          .first;
      expect(queueA.pending['quick_sale_favorite_set'], 1);
      expect(queueB.pending['quick_sale_favorite_set'], 1);
    },
  );

  test(
    'Venta rápida sincroniza secciones y productos por push/pull y respeta favoritos por usuario',
    () async {
      final db1 = VendoDatabase(NativeDatabase.memory());
      addTearDown(db1.close);
      final db2 = VendoDatabase(NativeDatabase.memory());
      addTearDown(db2.close);

      const companyId = '11111111-1111-4111-8111-111111111111';
      const storeId = '22222222-2222-4222-8222-222222222222';
      const userA = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
      const userB = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';

      final api = _FakeQuickSaleSyncApi(
        companyId: companyId,
        storeId: storeId,
      );
      final catalogRepo1 = CatalogRepository(db: db1, syncApi: api);
      final salesRepo1 = SalesRepository(db: db1);
      final catalogRepo2 = CatalogRepository(db: db2, syncApi: api);
      final salesRepo2 = SalesRepository(db: db2);

      final dulces = await salesRepo1.createQuickSaleSection(
        companyId: companyId,
        storeId: storeId,
        name: 'Dulces',
        iconEmoji: '🍬',
      );
      final chicleId = await catalogRepo1.createProductOffline(
        companyId: companyId,
        storeId: storeId,
        name: 'Chicle',
        sku: 'CH-1',
        unit: 'pieza',
        quantityScale: 1,
        salePriceCents: 100,
        initialStockQty: 10,
      );
      await salesRepo1.setQuickSaleProductSection(
        companyId: companyId,
        storeId: storeId,
        productId: chicleId,
        sectionId: dulces.id,
      );
      await salesRepo1.toggleQuickSaleFavorite(
        companyId: companyId,
        storeId: storeId,
        userId: userA,
        productId: chicleId,
      );

      // Si User B sincroniza en el mismo dispositivo offline, no debe enviar el favorito pendiente de User A.
      await catalogRepo1.syncStore(
        accessToken: 'token-b',
        companyId: companyId,
        storeId: storeId,
        userId: userB,
        onPullQuickSale: ({
          required sections,
          required quickProducts,
          required userFavorites,
        }) =>
            salesRepo1.restoreSyncedQuickSale(
          companyId: companyId,
          storeId: storeId,
          userId: userB,
          sections: sections,
          quickProducts: quickProducts,
          userFavorites: userFavorites,
        ),
      );
      expect(
        api.pushedEntityTypes.contains('quick_sale_favorite_set'),
        isFalse,
      );
      expect(
        api.pushedEntityTypes,
        containsAll([
          'quick_sale_section_create',
          'product_create',
          'quick_sale_product_set'
        ]),
      );

      // Ahora User A sincroniza: su favorito sí se envía y queda en el servidor para User A.
      await catalogRepo1.syncStore(
        accessToken: 'token-a',
        companyId: companyId,
        storeId: storeId,
        userId: userA,
        onPullQuickSale: ({
          required sections,
          required quickProducts,
          required userFavorites,
        }) =>
            salesRepo1.restoreSyncedQuickSale(
          companyId: companyId,
          storeId: storeId,
          userId: userA,
          sections: sections,
          quickProducts: quickProducts,
          userFavorites: userFavorites,
        ),
      );
      expect(api.pushedEntityTypes.contains('quick_sale_favorite_set'), isTrue);

      // Dispositivo 2 inicia con User A: recibe sección Dulces 🍬, Chicle en Venta rápida y su favorito.
      await catalogRepo2.syncStore(
        accessToken: 'token-a',
        companyId: companyId,
        storeId: storeId,
        userId: userA,
        onPullQuickSale: ({
          required sections,
          required quickProducts,
          required userFavorites,
        }) =>
            salesRepo2.restoreSyncedQuickSale(
          companyId: companyId,
          storeId: storeId,
          userId: userA,
          sections: sections,
          quickProducts: quickProducts,
          userFavorites: userFavorites,
        ),
      );

      final db2Sections = await salesRepo2
          .watchQuickSaleSections(companyId: companyId, storeId: storeId)
          .first;
      expect(db2Sections.map((s) => '${s.iconEmoji}:${s.name}').toList(),
          ['🍬:Dulces']);

      final db2ProductsUserA = await salesRepo2
          .watchQuickSaleProducts(
            companyId: companyId,
            storeId: storeId,
            userId: userA,
            filter: 'favorites',
          )
          .first;
      expect(db2ProductsUserA.map((p) => p.product.name).toList(), ['Chicle']);
      expect(db2ProductsUserA.single.sectionId, dulces.id);

      // En Dispositivo 2, User B ve la sección Dulces y Chicle en la sección, pero SIN favorito de User A.
      final db2ProductsUserB = await salesRepo2
          .watchQuickSaleProducts(
            companyId: companyId,
            storeId: storeId,
            userId: userB,
            filter: 'favorites',
          )
          .first;
      expect(db2ProductsUserB, isEmpty);
      final db2SecProductsUserB = await salesRepo2
          .watchQuickSaleProducts(
            companyId: companyId,
            storeId: storeId,
            userId: userB,
            filter: 'sec:${dulces.id}',
          )
          .first;
      expect(
          db2SecProductsUserB.map((p) => p.product.name).toList(), ['Chicle']);
    },
  );
}

class _FakeQuickSaleSyncApi extends CatalogSyncApi {
  _FakeQuickSaleSyncApi({
    required this.companyId,
    required this.storeId,
  });

  final String companyId;
  final String storeId;
  final List<String> pushedEntityTypes = [];
  final Map<String, ProductEntity> _products = {};
  final Map<String, Map<String, dynamic>> _sections = {};
  final Map<String, Map<String, dynamic>> _quickProducts = {};
  final Map<String, List<Map<String, dynamic>>> _userFavorites = {};

  @override
  Future<List<SyncPushOutcome>> pushMutations({
    required String accessToken,
    required String storeId,
    required List<Map<String, dynamic>> mutations,
  }) async {
    final now = DateTime.now().toUtc();
    final outcomes = <SyncPushOutcome>[];
    for (final mutation in mutations) {
      final entityType = mutation['entity_type'] as String;
      final entityId = mutation['entity_id'] as String;
      final payload = mutation['payload'] as Map<String, dynamic>;
      pushedEntityTypes.add(entityType);

      if (entityType == 'product_create') {
        final prod = ProductEntity(
          id: entityId,
          companyId: companyId,
          storeId: this.storeId,
          name: payload['name'] as String,
          sku: payload['sku'] as String,
          unit: payload['unit'] as String,
          quantityScale: (payload['quantity_scale'] as num).toInt(),
          salePriceCents: (payload['sale_price_cents'] as num).toInt(),
          stockQty: (payload['initial_stock_qty'] as num?)?.toInt() ?? 0,
          needsStockReview: false,
          isActive: true,
          version: 1,
          createdAt: now,
          updatedAt: now,
        );
        _products[entityId] = prod;
        outcomes.add(
          SyncPushOutcome(
            operationId: mutation['operation_id'] as String,
            entityType: entityType,
            entityId: entityId,
            status: 'applied',
            product: prod,
          ),
        );
      } else if (entityType == 'quick_sale_section_create') {
        final row = <String, dynamic>{
          'id': entityId,
          'company_id': companyId,
          'store_id': this.storeId,
          'name': payload['name'] as String,
          'icon_emoji': payload['icon_emoji'],
          'sort_order': payload['sort_order'] ?? 0,
          'created_at': now.toIso8601String(),
          'updated_at': now.toIso8601String(),
          'deleted_at': null,
        };
        _sections[entityId] = row;
        outcomes.add(
          SyncPushOutcome(
            operationId: mutation['operation_id'] as String,
            entityType: entityType,
            entityId: entityId,
            status: 'applied',
            quickSaleSection: row,
          ),
        );
      } else if (entityType == 'quick_sale_section_delete') {
        final existing = _sections[entityId];
        if (existing != null) {
          existing['deleted_at'] = now.toIso8601String();
          existing['updated_at'] = now.toIso8601String();
        }
        outcomes.add(
          SyncPushOutcome(
            operationId: mutation['operation_id'] as String,
            entityType: entityType,
            entityId: entityId,
            status: 'applied',
            quickSaleSection: existing,
          ),
        );
      } else if (entityType == 'quick_sale_product_set') {
        final row = <String, dynamic>{
          'product_id': entityId,
          'company_id': companyId,
          'store_id': this.storeId,
          'section_id': payload['section_id'],
          'is_quick_sale': payload['is_quick_sale'] ?? false,
          'updated_at': now.toIso8601String(),
        };
        _quickProducts[entityId] = row;
        outcomes.add(
          SyncPushOutcome(
            operationId: mutation['operation_id'] as String,
            entityType: entityType,
            entityId: entityId,
            status: 'applied',
            quickSaleProduct: row,
          ),
        );
      } else if (entityType == 'quick_sale_favorite_set') {
        final ownerId = accessToken == 'token-a'
            ? 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'
            : 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
        final row = <String, dynamic>{
          'product_id': entityId,
          'user_id': ownerId,
          'company_id': companyId,
          'store_id': this.storeId,
          'is_favorite': payload['is_favorite'] ?? false,
          'applied_count': payload['applied_count'] ?? 0,
          'last_applied_at': payload['last_applied_at'],
          'favorited_at': payload['favorited_at'],
          'updated_at': now.toIso8601String(),
        };
        final list = _userFavorites.putIfAbsent(ownerId, () => []);
        list.removeWhere((e) => e['product_id'] == entityId);
        list.add(row);
        outcomes.add(
          SyncPushOutcome(
            operationId: mutation['operation_id'] as String,
            entityType: entityType,
            entityId: entityId,
            status: 'applied',
            quickSaleFavorite: row,
          ),
        );
      }
    }
    return outcomes;
  }

  @override
  Future<SyncPullPayload> pullDelta({
    required String accessToken,
    required String storeId,
    DateTime? since,
    DateTime? salesSince,
    bool includeAllSales = false,
  }) async {
    final ownerId = accessToken == 'token-a'
        ? 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'
        : 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
    return SyncPullPayload(
      serverTime: DateTime.now().toUtc(),
      categories: const [],
      products: _products.values.toList(),
      quickSaleSections: _sections.values.toList(),
      quickSaleProducts: _quickProducts.values.toList(),
      quickSaleUserFavorites: _userFavorites[ownerId] ?? const [],
    );
  }
}
