import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:vendo/core/database/vendo_database.dart';
import 'package:vendo/features/auth/data/auth_api_client.dart';
import 'package:vendo/features/auth/domain/auth_models.dart';
import 'package:vendo/features/auth/presentation/auth_controller.dart';
import 'package:vendo/features/products/data/catalog_repository.dart';
import 'package:vendo/features/products/data/catalog_sync_api.dart';
import 'package:vendo/features/products/domain/catalog_models.dart';
import 'package:vendo/features/sales/data/sales_repository.dart';

final vendoDatabaseProvider = Provider<VendoDatabase>((ref) {
  final db = VendoDatabase();
  ref.onDispose(db.close);
  return db;
});

final catalogSyncApiProvider = Provider<CatalogSyncApi>(
  (ref) => CatalogSyncApi(),
);

final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  return CatalogRepository(
    db: ref.watch(vendoDatabaseProvider),
    syncApi: ref.watch(catalogSyncApiProvider),
  );
});

class CatalogFilter {
  static const int defaultPageSize = 50;

  const CatalogFilter({
    this.query = '',
    this.categoryId,
    this.includeInactive = false,
    this.stockFilter = 'all',
    this.limit = defaultPageSize,
  });

  final String query;
  final String? categoryId;
  final bool includeInactive;
  final String stockFilter;
  final int limit;

  CatalogFilter copyWith({
    String? query,
    String? categoryId,
    bool clearCategory = false,
    bool? includeInactive,
    String? stockFilter,
    int? limit,
  }) {
    return CatalogFilter(
      query: query ?? this.query,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      includeInactive: includeInactive ?? this.includeInactive,
      stockFilter: stockFilter ?? this.stockFilter,
      limit: limit ?? this.limit,
    );
  }
}

class CatalogFilterNotifier extends Notifier<CatalogFilter> {
  @override
  CatalogFilter build() => const CatalogFilter();

  void setQuery(String query) => state = state.copyWith(
        query: query,
        limit: CatalogFilter.defaultPageSize,
      );

  void setCategory(String? categoryId) {
    if (categoryId == null) {
      state = state.copyWith(
        clearCategory: true,
        limit: CatalogFilter.defaultPageSize,
      );
    } else {
      state = state.copyWith(
        categoryId: categoryId,
        limit: CatalogFilter.defaultPageSize,
      );
    }
  }

  void setIncludeInactive(bool value) => state = state.copyWith(
        includeInactive: value,
        limit: CatalogFilter.defaultPageSize,
      );

  void setStockFilter(String value) => state = state.copyWith(
        stockFilter: value,
        limit: CatalogFilter.defaultPageSize,
      );

  void loadMore() => state =
      state.copyWith(limit: state.limit + CatalogFilter.defaultPageSize);
}

final catalogFilterProvider =
    NotifierProvider<CatalogFilterNotifier, CatalogFilter>(
  CatalogFilterNotifier.new,
);

final storeCategoriesProvider = StreamProvider<List<CategoryEntity>>((ref) {
  final session = ref.watch(authControllerProvider).session;
  final store = session?.activeStore;
  if (session == null || store == null) {
    return Stream.value(const <CategoryEntity>[]);
  }
  return ref.watch(catalogRepositoryProvider).watchCategories(
        companyId: session.company.id,
        storeId: store.id,
      );
});

final storeProductsProvider = StreamProvider<List<ProductEntity>>((ref) {
  final session = ref.watch(authControllerProvider).session;
  final store = session?.activeStore;
  final filter = ref.watch(catalogFilterProvider);
  if (session == null || store == null) {
    return Stream.value(const <ProductEntity>[]);
  }
  return ref.watch(catalogRepositoryProvider).watchProducts(
        companyId: session.company.id,
        storeId: store.id,
        query: filter.query,
        categoryId: filter.categoryId,
        includeInactive: filter.includeInactive,
        stockFilter: filter.stockFilter,
        limit: filter.limit + 1,
      );
});

const CatalogStockSummary emptyCatalogStockSummary = (
  totalCount: 0,
  outOfStockCount: 0,
  lowStockCount: 0,
);

final storeStockSummaryProvider = StreamProvider<CatalogStockSummary>((ref) {
  final session = ref.watch(authControllerProvider).session;
  final store = session?.activeStore;
  final filter = ref.watch(catalogFilterProvider);
  if (session == null || store == null) {
    return Stream.value(emptyCatalogStockSummary);
  }
  return ref.watch(catalogRepositoryProvider).watchStockSummary(
        companyId: session.company.id,
        storeId: store.id,
        query: filter.query,
        categoryId: filter.categoryId,
        includeInactive: filter.includeInactive,
      );
});

final storeSyncQueueProvider =
    StreamProvider.autoDispose<({Map<String, int> pending, int needsReview})>(
        (ref) {
  final session = ref.watch(authControllerProvider).session;
  final store = session?.activeStore;
  if (session == null || store == null) {
    return Stream.value((pending: const {}, needsReview: 0));
  }
  return ref.watch(catalogRepositoryProvider).watchSyncQueue(
        companyId: session.company.id,
        storeId: store.id,
        userId: session.user.id,
      );
});

final lastStoreSyncProvider = StreamProvider.autoDispose<DateTime?>((ref) {
  final session = ref.watch(authControllerProvider).session;
  final store = session?.activeStore;
  if (session == null || store == null) return Stream.value(null);
  return ref.watch(catalogRepositoryProvider).watchLastSync(
        companyId: session.company.id,
        storeId: store.id,
      );
});

final offlineModeProvider = StreamProvider.autoDispose<bool>((ref) {
  return ref.watch(catalogRepositoryProvider).watchOfflineMode();
});

final syncConnectionProvider = StreamProvider.autoDispose<bool>((ref) async* {
  final offlineAsync = ref.watch(offlineModeProvider);
  if (offlineAsync.isLoading || (offlineAsync.valueOrNull ?? true)) {
    yield false;
    return;
  }
  final api = ref.watch(catalogSyncApiProvider);
  yield await api.isServerReachable();
  yield* Stream<void>.periodic(const Duration(seconds: 15), (_) {})
      .asyncMap((_) => api.isServerReachable());
});

class SyncStatusState {
  const SyncStatusState({
    this.isSyncing = false,
    this.storeId,
    this.summary,
    this.errorMessage,
  });
  final bool isSyncing;
  final String? storeId;
  final SyncSummary? summary;
  final String? errorMessage;
}

final autoSyncEnabledProvider = Provider<bool>((ref) => true);

final autoSyncIntervalProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 20),
);

class CatalogSyncController extends Notifier<SyncStatusState> {
  @override
  SyncStatusState build() => const SyncStatusState();

  Future<void> setOfflineMode(bool enabled) async {
    await ref.read(catalogRepositoryProvider).setOfflineMode(enabled);
    if (!enabled) {
      ref.invalidate(syncConnectionProvider);
    }
  }

  Future<bool> syncActiveStore({bool silent = false}) async {
    final session = ref.read(authControllerProvider).session;
    final store = session?.activeStore;
    if (session == null || store == null || state.isSyncing) return false;

    final previousSummary = state.storeId == store.id ? state.summary : null;
    state = SyncStatusState(
      isSyncing: true,
      storeId: store.id,
      summary: previousSummary,
    );
    try {
      final summary = await _runSyncWithRefresh(
        session: session,
        storeId: store.id,
      );
      state = SyncStatusState(storeId: store.id, summary: summary);
      return true;
    } catch (error) {
      final isConnectivityError = error is SocketException ||
          error is TimeoutException ||
          error is http.ClientException;
      if (silent && isConnectivityError) {
        state = SyncStatusState(
          storeId: store.id,
          summary: previousSummary,
        );
        return false;
      }
      final message = switch (error) {
        ApiException(statusCode: 401) =>
          'Tu sesión ya no es válida. Vuelve a iniciar sesión con la misma cuenta.',
        ApiException(statusCode: 403) =>
          'Tu cuenta no tiene acceso para sincronizar esta tienda.',
        ApiException(:final statusCode) =>
          'El servidor no completó la sincronización (HTTP $statusCode).',
        SyncProcessingException(:final step, :final errorType) =>
          'La app no pudo $step ($errorType).',
        _ when isConnectivityError =>
          'Sin conexión con el servidor. Tus cambios siguen guardados en este teléfono.',
        _ => 'La sincronización quedó incompleta (${error.runtimeType}).',
      };
      state = SyncStatusState(
        storeId: store.id,
        summary: previousSummary,
        errorMessage: message,
      );
      return false;
    }
  }

  Future<SyncSummary> _runSyncWithRefresh({
    required AuthSession session,
    required String storeId,
  }) async {
    Future<SyncSummary> run(String accessToken) {
      final salesRepo = SalesRepository(db: ref.read(vendoDatabaseProvider));
      return ref.read(catalogRepositoryProvider).syncStore(
            accessToken: accessToken,
            companyId: session.company.id,
            storeId: storeId,
            userId: session.user.id,
            onPullSales: (sales) => salesRepo.restoreSyncedSales(
              companyId: session.company.id,
              storeId: storeId,
              sales: sales,
            ),
            onPullQuickSale: ({
              required sections,
              required quickProducts,
              required userFavorites,
            }) =>
                salesRepo.restoreSyncedQuickSale(
              companyId: session.company.id,
              storeId: storeId,
              userId: session.user.id,
              sections: sections,
              quickProducts: quickProducts,
              userFavorites: userFavorites,
            ),
          );
    }

    try {
      return await run(session.accessToken);
    } on ApiException catch (e) {
      if (e.statusCode != 401) rethrow;
      final refreshed = await ref
          .read(authControllerProvider.notifier)
          .refreshSessionIfPossible();
      if (refreshed == null) rethrow;
      return run(refreshed.accessToken);
    }
  }
}

final catalogSyncControllerProvider =
    NotifierProvider<CatalogSyncController, SyncStatusState>(
  CatalogSyncController.new,
);

/// Coordina la sincronización automática al iniciar sesión, tras cambios locales
/// y periódicamente mientras la app esté en línea y en primer plano.
class AutoSyncCoordinator {
  AutoSyncCoordinator(this._ref) {
    _init();
  }

  final Ref _ref;
  Timer? _periodicTimer;
  Timer? _debounceTimer;
  bool _isForeground = true;
  bool _disposed = false;
  int _lastPendingCount = 0;
  String? _lastSessionStoreKey;

  bool get _canAutoSync =>
      _ref.read(autoSyncEnabledProvider) &&
      (_ref.read(offlineModeProvider).valueOrNull == false);

  void _init() {
    if (!_ref.read(autoSyncEnabledProvider)) return;

    _ref.listen<AsyncValue<bool>>(
      offlineModeProvider,
      (prev, next) => _onOfflineModeChanged(
        wasOffline: prev?.valueOrNull,
        isOffline: next.valueOrNull,
      ),
      fireImmediately: true,
    );

    _ref.listen<AuthState>(
      authControllerProvider,
      (prev, next) => _onSessionChanged(next.session),
      fireImmediately: true,
    );

    _ref.listen<AsyncValue<({Map<String, int> pending, int needsReview})>>(
      storeSyncQueueProvider,
      (prev, next) {
        final counts = next.valueOrNull?.pending;
        if (counts == null) return;
        final total = counts.values.fold<int>(0, (sum, c) => sum + c);
        if (total > _lastPendingCount && total > 0) {
          _scheduleDebouncedSync();
        }
        _lastPendingCount = total;
      },
    );

    _ref.listen<AsyncValue<bool>>(
      syncConnectionProvider,
      (prev, next) {
        final wasOnline = prev?.valueOrNull ?? false;
        final isOnline = next.valueOrNull ?? false;
        if (!wasOnline && isOnline) {
          _triggerSyncIfReady();
        }
      },
    );
  }

  void _onOfflineModeChanged({bool? wasOffline, bool? isOffline}) {
    if (_disposed) return;
    if (isOffline != false) {
      _debounceTimer?.cancel();
      _stopPeriodicTimer();
      return;
    }
    if (wasOffline == true) {
      _ref.invalidate(syncConnectionProvider);
    }
    if (_lastSessionStoreKey != null && _isForeground) {
      _startPeriodicTimer();
      Future<void>.microtask(_triggerSyncIfReady);
    }
  }

  void _onSessionChanged(AuthSession? session) {
    final store = session?.activeStore;
    final key = (session == null || store == null)
        ? null
        : '${session.user.id}:${store.id}';
    if (key == _lastSessionStoreKey) return;
    _lastSessionStoreKey = key;
    _lastPendingCount = 0;
    _debounceTimer?.cancel();
    _stopPeriodicTimer();

    if (key != null && _canAutoSync) {
      _startPeriodicTimer();
      Future<void>.microtask(_triggerSyncIfReady);
    }
  }

  void onAppResumed() {
    _isForeground = true;
    if (!_canAutoSync) return;
    final session = _ref.read(authControllerProvider).session;
    if (session?.activeStore == null) return;
    _startPeriodicTimer();
    _ref.invalidate(syncConnectionProvider);
    _triggerSyncIfReady();
  }

  void onAppPaused() {
    _isForeground = false;
    _debounceTimer?.cancel();
    _stopPeriodicTimer();
  }

  void _startPeriodicTimer() {
    if (_disposed ||
        !_isForeground ||
        !_canAutoSync ||
        _periodicTimer != null) {
      return;
    }
    final interval = _ref.read(autoSyncIntervalProvider);
    _periodicTimer = Timer.periodic(interval, (_) {
      _checkAndSync();
    });
  }

  void _stopPeriodicTimer() {
    _periodicTimer?.cancel();
    _periodicTimer = null;
  }

  void _scheduleDebouncedSync() {
    if (_disposed || !_isForeground || !_canAutoSync) return;
    _debounceTimer?.cancel();
    _debounceTimer =
        Timer(const Duration(milliseconds: 450), _triggerSyncIfReady);
  }

  Future<void> _checkAndSync() async {
    if (_disposed || !_isForeground || !_canAutoSync) return;
    final session = _ref.read(authControllerProvider).session;
    if (session?.activeStore == null) return;
    final reachable =
        await _ref.read(catalogSyncApiProvider).isServerReachable();
    if (!reachable || _disposed || !_isForeground || !_canAutoSync) return;
    await _ref
        .read(catalogSyncControllerProvider.notifier)
        .syncActiveStore(silent: true);
  }

  Future<void> _triggerSyncIfReady() async {
    if (_disposed || !_isForeground || !_canAutoSync) return;
    final session = _ref.read(authControllerProvider).session;
    if (session?.activeStore == null) return;
    await _ref
        .read(catalogSyncControllerProvider.notifier)
        .syncActiveStore(silent: true);
  }

  void dispose() {
    _disposed = true;
    _debounceTimer?.cancel();
    _stopPeriodicTimer();
  }
}

final autoSyncCoordinatorProvider = Provider<AutoSyncCoordinator>((ref) {
  final coordinator = AutoSyncCoordinator(ref);
  ref.onDispose(coordinator.dispose);
  return coordinator;
});
