import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:vendo/features/auth/presentation/auth_controller.dart';
import 'package:vendo/features/products/domain/catalog_models.dart';
import 'package:vendo/features/products/presentation/catalog_controller.dart';
import 'package:vendo/features/sales/data/sales_repository.dart';
import 'package:vendo/features/sales/domain/sale_models.dart';

final salesRepositoryProvider = Provider<SalesRepository>((ref) {
  return SalesRepository(db: ref.watch(vendoDatabaseProvider));
});

class CartState {
  const CartState({
    this.items = const [],
    this.notes = '',
    this.paidInput = '',
    this.paymentMethod = 'cash',
    this.pendingOperationId,
    this.isSubmitting = false,
    this.errorMessage,
  });

  final List<CartItem> items;
  final String notes;
  final String paidInput;
  final String paymentMethod;
  final String? pendingOperationId;
  final bool isSubmitting;
  final String? errorMessage;

  bool get isCardPayment => paymentMethod == 'card';

  int get totalCents => items.fold(0, (sum, item) => sum + item.subtotalCents);
  bool get isEmpty => items.isEmpty;

  int? get paidCents {
    final trimmed = paidInput.trim();
    if (trimmed.isEmpty) return null;
    return parseMxnToCents(trimmed);
  }

  bool get hasInvalidPaidInput =>
      paidInput.trim().isNotEmpty && paidCents == null;

  int? get changeCents {
    final paid = paidCents;
    if (paid == null) return null;
    return paid - totalCents;
  }

  CartState copyWith({
    List<CartItem>? items,
    String? notes,
    String? paidInput,
    String? paymentMethod,
    String? pendingOperationId,
    bool clearPendingOperationId = false,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CartState(
      items: items ?? this.items,
      notes: notes ?? this.notes,
      paidInput: paidInput ?? this.paidInput,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      pendingOperationId: clearPendingOperationId
          ? null
          : (pendingOperationId ?? this.pendingOperationId),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class SalesCartController extends Notifier<CartState> {
  static const _uuid = Uuid();

  @override
  CartState build() {
    ref.watch(authControllerProvider.select((s) => s.session?.activeStore?.id));
    return const CartState();
  }

  bool addProduct(ProductEntity product) {
    if (!product.isActive) {
      state = state.copyWith(
        errorMessage: 'El producto "${product.name}" está desactivado.',
      );
      return false;
    }
    if (product.stockQty <= 0) {
      state = state.copyWith(
        errorMessage: 'Sin existencias disponibles para "${product.name}".',
      );
      return false;
    }

    final existingIndex =
        state.items.indexWhere((i) => i.productId == product.id);
    if (existingIndex == -1) {
      final initialQty = product.quantityScale <= 1
          ? 1
          : (product.stockQty >= product.quantityScale
              ? product.quantityScale
              : product.stockQty);
      state = state.copyWith(
        items: [
          ...state.items,
          CartItem.fromProduct(product, quantity: initialQty),
        ],
        clearPendingOperationId: true,
        clearError: true,
      );
      return true;
    }

    final existing = state.items[existingIndex];
    final nextQty = existing.quantity + existing.stepQuantity;
    if (nextQty > product.stockQty) {
      final available = formatScaledQuantity(
        product.stockQty,
        product.quantityScale,
        product.unit,
      );
      state = state.copyWith(
        errorMessage:
            'Existencia insuficiente para "${product.name}". Disponible: $available.',
      );
      return false;
    }

    final updated = [...state.items];
    updated[existingIndex] = existing.copyWith(
      quantity: nextQty,
      availableStockQty: product.stockQty,
    );
    state = state.copyWith(
      items: updated,
      clearPendingOperationId: true,
      clearError: true,
    );
    return true;
  }

  bool incrementItem(String productId) {
    final idx = state.items.indexWhere((i) => i.productId == productId);
    if (idx == -1) return false;
    final item = state.items[idx];
    final nextQty = item.quantity + item.stepQuantity;
    if (nextQty > item.availableStockQty) {
      final available = formatScaledQuantity(
        item.availableStockQty,
        item.quantityScale,
        item.unit,
      );
      state = state.copyWith(
        errorMessage:
            'No puedes superar las existencias de "${item.productName}" ($available).',
      );
      return false;
    }
    final updated = [...state.items];
    updated[idx] = item.copyWith(quantity: nextQty);
    state = state.copyWith(
      items: updated,
      clearPendingOperationId: true,
      clearError: true,
    );
    return true;
  }

  void decrementItem(String productId) {
    final idx = state.items.indexWhere((i) => i.productId == productId);
    if (idx == -1) return;
    final item = state.items[idx];
    final nextQty = item.quantity - item.stepQuantity;
    if (nextQty <= 0) {
      removeItem(productId);
      return;
    }
    final updated = [...state.items];
    updated[idx] = item.copyWith(quantity: nextQty);
    state = state.copyWith(
      items: updated,
      clearPendingOperationId: true,
      clearError: true,
    );
  }

  bool setItemQuantity(String productId, int quantity) {
    final idx = state.items.indexWhere((i) => i.productId == productId);
    if (idx == -1) return false;
    if (quantity <= 0) {
      removeItem(productId);
      return true;
    }
    final item = state.items[idx];
    if (quantity > item.availableStockQty) {
      final available = formatScaledQuantity(
        item.availableStockQty,
        item.quantityScale,
        item.unit,
      );
      state = state.copyWith(
        errorMessage:
            'Existencia insuficiente para "${item.productName}". Disponible: $available.',
      );
      return false;
    }
    final updated = [...state.items];
    updated[idx] = item.copyWith(quantity: quantity);
    state = state.copyWith(
      items: updated,
      clearPendingOperationId: true,
      clearError: true,
    );
    return true;
  }

  void removeItem(String productId) {
    state = state.copyWith(
      items: state.items.where((i) => i.productId != productId).toList(),
      clearPendingOperationId: true,
      clearError: true,
    );
  }

  void setNotes(String notes) {
    state = state.copyWith(
      notes: notes,
      clearPendingOperationId: true,
    );
  }

  void setPaidInput(String value) {
    state = state.copyWith(
      paidInput: value,
      clearError: true,
    );
  }

  void setPaymentMethod(String method) {
    final normalized = method == 'card' ? 'card' : 'cash';
    state = state.copyWith(
      paymentMethod: normalized,
      paidInput: normalized == 'card' ? '' : state.paidInput,
      clearPendingOperationId: true,
      clearError: true,
    );
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  Future<SaleConfirmationReceipt?> confirmSale() async {
    if (state.isSubmitting) return null;
    if (state.items.isEmpty) {
      state = state.copyWith(
        errorMessage: 'Agrega al menos un producto antes de confirmar.',
      );
      return null;
    }

    if (!state.isCardPayment && state.hasInvalidPaidInput) {
      state = state.copyWith(
        errorMessage: 'Ingresa un monto recibido válido (ej. 500 o 500.00).',
      );
      return null;
    }

    final paidCents = state.isCardPayment ? null : state.paidCents;
    if (paidCents != null && paidCents < state.totalCents) {
      state = state.copyWith(
        errorMessage:
            'El pago recibido (${formatCentsMxn(paidCents)}) es menor al total (${formatCentsMxn(state.totalCents)}).',
      );
      return null;
    }

    final session = ref.read(authControllerProvider).session;
    final store = session?.activeStore;
    if (session == null || store == null) {
      state = state.copyWith(
        errorMessage: 'Selecciona una tienda activa para registrar ventas.',
      );
      return null;
    }

    final opId = state.pendingOperationId ?? _uuid.v4();
    state = state.copyWith(
      isSubmitting: true,
      pendingOperationId: opId,
      clearError: true,
    );

    try {
      final fullName = session.user.fullName.trim();
      final userName = fullName.isNotEmpty ? fullName : session.user.username;
      final receipt =
          await ref.read(salesRepositoryProvider).confirmSaleOffline(
                companyId: session.company.id,
                storeId: store.id,
                userId: session.user.id,
                userName: userName,
                paymentMethod: state.paymentMethod,
                items: state.items,
                notes: state.notes,
                operationId: opId,
              );
      state = const CartState();
      return SaleConfirmationReceipt(
        sale: receipt.sale,
        itemCount: receipt.itemCount,
        amountPaidCents: paidCents,
        changeCents:
            paidCents != null ? paidCents - receipt.sale.totalCents : null,
        syncedImmediately: receipt.syncedImmediately,
      );
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: e.toString(),
      );
      return null;
    }
  }
}

final salesCartControllerProvider =
    NotifierProvider<SalesCartController, CartState>(
  SalesCartController.new,
);

final salesSearchQueryProvider = StateProvider<String>((ref) => '');
final salesSearchLimitProvider = StateProvider<int>((ref) => 40);

final salesSearchResultsProvider = StreamProvider<List<ProductEntity>>((ref) {
  final session = ref.watch(authControllerProvider).session;
  final store = session?.activeStore;
  final query = ref.watch(salesSearchQueryProvider).trim();
  final limit = ref.watch(salesSearchLimitProvider);
  if (session == null || store == null || query.isEmpty) {
    return Stream.value(const <ProductEntity>[]);
  }
  return ref.watch(catalogRepositoryProvider).watchProducts(
        companyId: session.company.id,
        storeId: store.id,
        query: query,
        includeInactive: false,
        limit: limit + 1,
      );
});

final quickSaleProductsProvider = StreamProvider<List<QuickSaleProduct>>((ref) {
  final session = ref.watch(authControllerProvider).session;
  final store = session?.activeStore;
  if (session == null || store == null) {
    return Stream.value(const <QuickSaleProduct>[]);
  }
  return ref.watch(salesRepositoryProvider).watchQuickSaleProducts(
        companyId: session.company.id,
        storeId: store.id,
        userId: session.user.id,
      );
});

typedef QuickSalePageRequest = ({
  String query,
  String filter,
  String sortMode,
  int limit,
});

final quickSalePageProvider =
    StreamProvider.family<List<QuickSaleProduct>, QuickSalePageRequest>(
        (ref, req) {
  final session = ref.watch(authControllerProvider).session;
  final store = session?.activeStore;
  if (session == null || store == null) {
    return Stream.value(const <QuickSaleProduct>[]);
  }
  return ref.watch(salesRepositoryProvider).watchQuickSaleProducts(
        companyId: session.company.id,
        storeId: store.id,
        userId: session.user.id,
        query: req.query,
        filter: req.filter,
        sortMode: req.sortMode,
        limit: req.limit + 1,
      );
});

final quickSaleSectionsProvider = StreamProvider<List<QuickSaleSection>>((ref) {
  final session = ref.watch(authControllerProvider).session;
  final store = session?.activeStore;
  if (session == null || store == null) {
    return Stream.value(const <QuickSaleSection>[]);
  }
  return ref.watch(salesRepositoryProvider).watchQuickSaleSections(
        companyId: session.company.id,
        storeId: store.id,
      );
});

const QuickSaleFilterCounts emptyQuickSaleFilterCounts = (
  allActiveCount: 0,
  favoritesCount: 0,
  configuredCount: 0,
  noBarcodeCount: 0,
  bySectionId: <String, int>{},
);

final quickSaleFilterCountsProvider =
    StreamProvider<QuickSaleFilterCounts>((ref) {
  final session = ref.watch(authControllerProvider).session;
  final store = session?.activeStore;
  if (session == null || store == null) {
    return Stream.value(emptyQuickSaleFilterCounts);
  }
  return ref.watch(salesRepositoryProvider).watchQuickSaleFilterCounts(
        companyId: session.company.id,
        storeId: store.id,
        userId: session.user.id,
      );
});

/// `'favorites'`, `'frequent'`, `'no_barcode'`, o `'sec:<sectionId>'`.
final quickSaleFilterProvider = StateProvider<String>((ref) => 'favorites');
