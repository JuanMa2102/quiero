import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendo/app/theme/vendo_theme.dart';
import 'package:vendo/core/database/vendo_database.dart';
import 'package:vendo/features/auth/data/auth_api_client.dart';
import 'package:vendo/features/auth/domain/auth_models.dart';
import 'package:vendo/features/auth/presentation/auth_controller.dart';
import 'package:vendo/features/products/data/catalog_repository.dart';
import 'package:vendo/features/products/data/catalog_sync_api.dart';
import 'package:vendo/features/products/presentation/catalog_controller.dart';
import 'package:vendo/features/products/presentation/sync_status_screen.dart';
import 'package:vendo/features/sales/data/sales_repository.dart';
import 'package:vendo/features/sales/domain/sale_models.dart';

class _MemorySecureStorage extends FlutterSecureStorage {
  final Map<String, String> _store = {};

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async =>
      _store[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      _store.remove(key);
    } else {
      _store[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _store.remove(key);
  }
}

class _FakeAuthApi extends AuthApiClient {
  int refreshCalls = 0;

  @override
  Future<AuthSession> refreshSession(String refreshToken) async {
    refreshCalls += 1;
    return const AuthSession(
      accessToken: 'fresh-access-token',
      refreshToken: 'fresh-refresh-token',
      user: UserProfile(
        id: '33333333-3333-4333-8333-333333333333',
        username: 'cajero',
        fullName: 'Cajero Prueba',
      ),
      company: CompanyProfile(
        id: '11111111-1111-4111-8111-111111111111',
        name: 'Empresa Prueba',
        slug: 'empresa-prueba',
        role: 'owner',
      ),
      stores: [
        StoreAccess(
          id: '22222222-2222-4222-8222-222222222222',
          name: 'Tienda 1',
          code: 'T1',
          role: 'manager',
        ),
      ],
      activeStoreId: '22222222-2222-4222-8222-222222222222',
    );
  }
}

class _FakeAuthController extends AuthController {
  _FakeAuthController(this._initial);
  final AuthSession? _initial;

  @override
  AuthState build() => AuthState(session: _initial);

  void setSession(AuthSession? session) {
    state = AuthState(session: session);
  }
}

class _FakeSyncApi extends CatalogSyncApi {
  _FakeSyncApi({this.requireFreshToken = false});

  final bool requireFreshToken;
  bool reachable = true;
  int reachableCalls = 0;
  int pullCalls = 0;
  int pushCalls = 0;
  DateTime? lastReceivedSalesSince;
  bool? lastReceivedIncludeAllSales;
  final List<Map<String, dynamic>> serverSales = [];
  final List<String> pushedOperationIds = [];

  @override
  Future<bool> isServerReachable() async {
    reachableCalls += 1;
    return reachable;
  }

  @override
  Future<List<SyncPushOutcome>> pushMutations({
    required String accessToken,
    required String storeId,
    required List<Map<String, dynamic>> mutations,
  }) async {
    if (requireFreshToken && accessToken != 'fresh-access-token') {
      throw ApiException('Token expirado.', statusCode: 401);
    }
    pushCalls += 1;
    final outcomes = <SyncPushOutcome>[];
    for (final m in mutations) {
      pushedOperationIds.add(m['operation_id'] as String);
      outcomes.add(
        SyncPushOutcome(
          operationId: m['operation_id'] as String,
          entityType: m['entity_type'] as String,
          entityId: m['entity_id'] as String,
          status: 'applied',
        ),
      );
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
    if (requireFreshToken && accessToken != 'fresh-access-token') {
      throw ApiException('Token expirado.', statusCode: 401);
    }
    pullCalls += 1;
    lastReceivedSalesSince = salesSince;
    lastReceivedIncludeAllSales = includeAllSales;
    return SyncPullPayload(
      serverTime: DateTime.utc(2026, 12, 5, 6, 10),
      categories: const [],
      products: const [],
      sales: List<Map<String, dynamic>>.from(serverSales),
    );
  }
}

const _session = AuthSession(
  accessToken: 'expired-token',
  refreshToken: 'valid-refresh',
  user: UserProfile(
    id: '33333333-3333-4333-8333-333333333333',
    username: 'cajero',
    fullName: 'Cajero Prueba',
  ),
  company: CompanyProfile(
    id: '11111111-1111-4111-8111-111111111111',
    name: 'Empresa Prueba',
    slug: 'empresa-prueba',
    role: 'owner',
  ),
  stores: [
    StoreAccess(
      id: '22222222-2222-4222-8222-222222222222',
      name: 'Tienda 1',
      code: 'T1',
      role: 'manager',
    ),
  ],
  activeStoreId: '22222222-2222-4222-8222-222222222222',
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('migra esquema Drift v3 a v4 agregando last_sales_pull_at', () async {
    final tempDir = await Directory.systemTemp.createTemp('vendo_v3_mig_');
    final dbFile = File('${tempDir.path}/vendo_v3.sqlite');
    try {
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
              sale_id TEXT,
              sale_item_id TEXT,
              type TEXT NOT NULL,
              quantity_delta INTEGER NOT NULL,
              reason TEXT,
              operation_id TEXT NOT NULL,
              created_at INTEGER NOT NULL
            );
            CREATE TABLE local_sales (
              id TEXT NOT NULL PRIMARY KEY,
              company_id TEXT NOT NULL,
              store_id TEXT NOT NULL,
              created_by_user_id TEXT NOT NULL,
              folio TEXT NOT NULL,
              status TEXT NOT NULL DEFAULT 'completed',
              total_cents INTEGER NOT NULL,
              notes TEXT,
              cancellation_reason TEXT,
              operation_id TEXT NOT NULL,
              created_at INTEGER NOT NULL,
              cancelled_at INTEGER,
              synced_at INTEGER
            );
            CREATE TABLE local_sale_items (
              id TEXT NOT NULL PRIMARY KEY,
              company_id TEXT NOT NULL,
              store_id TEXT NOT NULL,
              sale_id TEXT NOT NULL,
              product_id TEXT NOT NULL,
              product_name_snapshot TEXT NOT NULL,
              sku_snapshot TEXT NOT NULL,
              unit_snapshot TEXT NOT NULL,
              quantity INTEGER NOT NULL,
              quantity_scale INTEGER NOT NULL DEFAULT 1,
              unit_price_cents INTEGER NOT NULL,
              unit_cost_cents INTEGER,
              subtotal_cents INTEGER NOT NULL
            );
            CREATE TABLE local_sale_notes (
              id TEXT NOT NULL PRIMARY KEY,
              sale_id TEXT NOT NULL REFERENCES local_sales(id),
              content TEXT NOT NULL,
              created_at TEXT NOT NULL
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
            INSERT INTO sync_checkpoints (store_id, company_id, last_pull_at)
            VALUES ('store-1', 'comp-1', 1764892800);
            PRAGMA user_version = 3;
          ''');
        },
      );
      final db = VendoDatabase(rawExecutor);
      final checkpoint = await db.select(db.syncCheckpoints).getSingle();
      expect(checkpoint.storeId, 'store-1');
      expect(checkpoint.lastSalesPullAt, isNull);
      await db.close();
    } finally {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    }
  });

  test(
    'syncActiveStore renueva token ante 401, descarga ventas de otros miembros y avanza lastSalesPullAt',
    () async {
      final db = VendoDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final fakeAuthApi = _FakeAuthApi();
      final fakeSyncApi = _FakeSyncApi(requireFreshToken: true);
      fakeSyncApi.serverSales.add({
        'id': '44444444-4444-4444-8444-444444444444',
        'company_id': _session.company.id,
        'store_id': _session.activeStore!.id,
        'created_by_user_id': '55555555-5555-4555-8555-555555555555',
        'created_by_user_name': 'Cajero Remoto',
        'folio': 'V-20261205-OTHER1',
        'status': 'completed',
        'payment_method': 'card',
        'total_cents': 15600,
        'notes': 'Venta de otro miembro',
        'cancellation_reason': null,
        'operation_id': 'op-other-1',
        'created_at': '2026-12-05T05:50:00Z',
        'cancelled_at': null,
        'synced_at': '2026-12-05T05:51:00Z',
        'items': [
          {
            'id': '66666666-6666-4666-8666-666666666666',
            'company_id': _session.company.id,
            'store_id': _session.activeStore!.id,
            'sale_id': '44444444-4444-4444-8444-444444444444',
            'product_id': '77777777-7777-4777-8777-777777777777',
            'product_name_snapshot': 'Bulto de Maíz',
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
      });

      final container = ProviderContainer(
        overrides: [
          vendoDatabaseProvider.overrideWithValue(db),
          secureStorageProvider.overrideWithValue(_MemorySecureStorage()),
          authApiClientProvider.overrideWithValue(fakeAuthApi),
          catalogSyncApiProvider.overrideWithValue(fakeSyncApi),
          autoSyncEnabledProvider.overrideWithValue(false),
          authControllerProvider
              .overrideWith(() => _FakeAuthController(_session)),
        ],
      );
      addTearDown(container.dispose);

      // Simular que ya existía checkpoint previo de catálogo sin sales pull
      await db.into(db.syncCheckpoints).insert(
            SyncCheckpointsCompanion.insert(
              storeId: _session.activeStore!.id,
              companyId: _session.company.id,
              lastPullAt: Value(DateTime.utc(2026, 12, 5, 5, 0)),
            ),
          );

      final ok = await container
          .read(catalogSyncControllerProvider.notifier)
          .syncActiveStore();
      expect(ok, isTrue);
      expect(fakeAuthApi.refreshCalls, 1);
      expect(container.read(authControllerProvider).session?.accessToken,
          'fresh-access-token');
      expect(fakeSyncApi.lastReceivedIncludeAllSales, isTrue);

      final saved = await SalesRepository(db: db).getSaleById(
        companyId: _session.company.id,
        storeId: _session.activeStore!.id,
        saleId: '44444444-4444-4444-8444-444444444444',
      );
      expect(saved, isNotNull);
      expect(saved?.folio, 'V-20261205-OTHER1');
      expect(saved?.createdByUserName, 'Cajero Remoto');
      expect(saved?.paymentMethod, 'card');

      // Siguiente sync usa sales_since incremental
      fakeSyncApi.serverSales.clear();
      await container
          .read(catalogSyncControllerProvider.notifier)
          .syncActiveStore();
      expect(fakeSyncApi.lastReceivedIncludeAllSales, isFalse);
      expect(
          fakeSyncApi.lastReceivedSalesSince, DateTime.utc(2026, 12, 5, 6, 10));
      expect(fakeSyncApi.lastReceivedSalesSince?.isUtc, isTrue);
    },
  );

  test(
    'AutoSyncCoordinator sincroniza al iniciar sesión, tras registrar una venta y periódicamente en línea',
    () async {
      final db = VendoDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final fakeSyncApi = _FakeSyncApi();
      final authCtrl = _FakeAuthController(null);

      final catalogRepo = CatalogRepository(db: db, syncApi: fakeSyncApi);
      await catalogRepo.createProductOffline(
        companyId: _session.company.id,
        storeId: _session.activeStore!.id,
        name: 'Maíz',
        sku: 'MZ-100',
        unit: 'bulto',
        quantityScale: 1,
        salePriceCents: 15600,
        initialStockQty: 20,
      );
      // Limpiar outbox inicial para probar el flujo limpio de sesión + venta nueva
      await db.delete(db.syncOutbox).go();

      final container = ProviderContainer(
        overrides: [
          vendoDatabaseProvider.overrideWithValue(db),
          catalogSyncApiProvider.overrideWithValue(fakeSyncApi),
          autoSyncIntervalProvider
              .overrideWithValue(const Duration(milliseconds: 80)),
          authControllerProvider.overrideWith(() => authCtrl),
        ],
      );
      addTearDown(container.dispose);

      container.read(autoSyncCoordinatorProvider);
      expect(fakeSyncApi.pullCalls, 0);

      // 1. Al iniciar sesión sincroniza automáticamente
      authCtrl.setSession(_session);
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(fakeSyncApi.pullCalls, greaterThanOrEqualTo(1));

      // 2. Al registrar una venta offline, la empuja automáticamente en cuanto pasa el debounce
      final product = (await catalogRepo
              .watchProducts(
                companyId: _session.company.id,
                storeId: _session.activeStore!.id,
              )
              .first)
          .single;
      await SalesRepository(db: db).confirmSaleOffline(
        companyId: _session.company.id,
        storeId: _session.activeStore!.id,
        userId: _session.user.id,
        items: [CartItem.fromProduct(product, quantity: 1)],
        operationId: 'auto-sale-op-1',
      );
      await Future<void>.delayed(const Duration(milliseconds: 650));
      expect(fakeSyncApi.pushedOperationIds, contains('auto-sale-op-1'));

      // 3. El timer periódico continúa sincronizando mientras está en línea
      final pullsBeforeTimer = fakeSyncApi.pullCalls;
      await Future<void>.delayed(const Duration(milliseconds: 220));
      expect(fakeSyncApi.pullCalls, greaterThan(pullsBeforeTimer));
    },
  );

  test(
    'Modo offline detiene sincronización automática y permite envío manual bajo demanda',
    () async {
      final db = VendoDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final fakeSyncApi = _FakeSyncApi();
      final authCtrl = _FakeAuthController(null);

      final catalogRepo = CatalogRepository(db: db, syncApi: fakeSyncApi);
      await catalogRepo.setOfflineMode(true);
      await catalogRepo.createProductOffline(
        companyId: _session.company.id,
        storeId: _session.activeStore!.id,
        name: 'Maíz',
        sku: 'MZ-100',
        unit: 'bulto',
        quantityScale: 1,
        salePriceCents: 15600,
        initialStockQty: 20,
      );
      await db.delete(db.syncOutbox).go();

      final container = ProviderContainer(
        overrides: [
          vendoDatabaseProvider.overrideWithValue(db),
          catalogSyncApiProvider.overrideWithValue(fakeSyncApi),
          autoSyncIntervalProvider
              .overrideWithValue(const Duration(milliseconds: 60)),
          authControllerProvider.overrideWith(() => authCtrl),
        ],
      );
      addTearDown(container.dispose);

      container.read(autoSyncCoordinatorProvider);
      authCtrl.setSession(_session);

      final product = (await catalogRepo
              .watchProducts(
                companyId: _session.company.id,
                storeId: _session.activeStore!.id,
              )
              .first)
          .single;
      await SalesRepository(db: db).confirmSaleOffline(
        companyId: _session.company.id,
        storeId: _session.activeStore!.id,
        userId: _session.user.id,
        items: [CartItem.fromProduct(product, quantity: 1)],
        operationId: 'offline-sale-1',
      );

      // Ni al iniciar sesión, ni tras venta local, ni tras esperar varios ciclos periódicos debe haber tráfico.
      await Future<void>.delayed(const Duration(milliseconds: 650));
      expect(fakeSyncApi.pullCalls, 0);
      expect(fakeSyncApi.pushCalls, 0);
      expect(fakeSyncApi.reachableCalls, 0);

      // Al sincronizar manualmente en Modo offline, sube el cambio pendiente una sola vez.
      final manualOk = await container
          .read(catalogSyncControllerProvider.notifier)
          .syncActiveStore();
      expect(manualOk, isTrue);
      expect(fakeSyncApi.pushedOperationIds, contains('offline-sale-1'));
      expect(fakeSyncApi.pullCalls, 1);

      // Nuevas ventas mientras sigue en Modo offline vuelven a quedar guardadas sin envío automático.
      await SalesRepository(db: db).confirmSaleOffline(
        companyId: _session.company.id,
        storeId: _session.activeStore!.id,
        userId: _session.user.id,
        items: [CartItem.fromProduct(product, quantity: 1)],
        operationId: 'offline-sale-2',
      );
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect(fakeSyncApi.pushedOperationIds, isNot(contains('offline-sale-2')));
      expect(fakeSyncApi.pullCalls, 1);

      // Al desactivar Modo offline, retoma la sincronización automática y sube lo pendiente.
      await container
          .read(catalogSyncControllerProvider.notifier)
          .setOfflineMode(false);
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(fakeSyncApi.pushedOperationIds, contains('offline-sale-2'));
      expect(fakeSyncApi.pullCalls, greaterThanOrEqualTo(2));
    },
  );

  testWidgets(
    'SyncStatusScreen permite activar Modo offline y subir pendientes con Sincronizar ahora',
    (tester) async {
      final db = VendoDatabase(NativeDatabase.memory());
      final fakeSyncApi = _FakeSyncApi();
      final authCtrl = _FakeAuthController(_session);
      final catalogRepo = CatalogRepository(db: db, syncApi: fakeSyncApi);

      await tester.runAsync(() async {
        final productId = await catalogRepo.createProductOffline(
          companyId: _session.company.id,
          storeId: _session.activeStore!.id,
          name: 'Azúcar',
          sku: 'AZ-1',
          unit: 'pieza',
          quantityScale: 1,
          salePriceCents: 2500,
          initialStockQty: 10,
        );
        final product = (await catalogRepo.getProductById(
          companyId: _session.company.id,
          storeId: _session.activeStore!.id,
          productId: productId,
        ))!;
        await db.delete(db.syncOutbox).go();
        await SalesRepository(db: db).confirmSaleOffline(
          companyId: _session.company.id,
          storeId: _session.activeStore!.id,
          userId: _session.user.id,
          items: [CartItem.fromProduct(product, quantity: 1)],
          operationId: 'ui-offline-sale-1',
        );
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            vendoDatabaseProvider.overrideWithValue(db),
            catalogSyncApiProvider.overrideWithValue(fakeSyncApi),
            autoSyncEnabledProvider.overrideWithValue(false),
            authControllerProvider.overrideWith(() => authCtrl),
          ],
          child: MaterialApp(
            theme: buildVendoLightTheme(),
            home: Scaffold(
              appBar: AppBar(actions: const [SyncStatusButton()]),
              body: const SyncStatusScreen(),
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sincronización'), findsWidgets);
      expect(find.text('1 cambio pendiente'), findsOneWidget);

      await tester.tap(find.byKey(const Key('offline-mode-switch')));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Modo offline activado'), findsOneWidget);
      expect(find.text('Offline'), findsOneWidget);
      expect(await tester.runAsync(() => catalogRepo.watchOfflineMode().first),
          isTrue);

      await tester.tap(find.text('Sincronizar ahora'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)),
      );
      await tester.pumpAndSettle();

      expect(fakeSyncApi.pushedOperationIds, contains('ui-offline-sale-1'));
      expect(find.text('No tienes cambios pendientes.'), findsOneWidget);
      expect(find.text('Modo offline activado'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
      await tester.runAsync(db.close);
    },
  );
}
