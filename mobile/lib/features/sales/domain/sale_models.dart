import 'package:vendo/features/products/domain/catalog_models.dart';

/// Calcula el subtotal de una partida en centavos usando aritmética entera
/// con redondeo half-up, sin usar punto flotante.
int computeLineSubtotalCents({
  required int unitPriceCents,
  required int quantity,
  required int quantityScale,
}) {
  if (quantity <= 0) {
    throw ArgumentError.value(quantity, 'quantity', 'Debe ser mayor a cero.');
  }
  if (quantityScale < 1) {
    throw ArgumentError.value(
      quantityScale,
      'quantityScale',
      'Debe ser mayor o igual a 1.',
    );
  }
  if (unitPriceCents < 0) {
    throw ArgumentError.value(
      unitPriceCents,
      'unitPriceCents',
      'El precio unitario no puede ser negativo.',
    );
  }
  return (unitPriceCents * quantity + (quantityScale ~/ 2)) ~/ quantityScale;
}

/// Genera un folio local legible y único por dispositivo para una venta.
String generateLocalSaleFolio(DateTime localTime, String saleId) {
  final y = localTime.year.toString().padLeft(4, '0');
  final m = localTime.month.toString().padLeft(2, '0');
  final d = localTime.day.toString().padLeft(2, '0');
  final hex = saleId.replaceAll('-', '').toUpperCase();
  final suffix = hex.length >= 6 ? hex.substring(0, 6) : hex.padRight(6, '0');
  return 'V-$y$m$d-$suffix';
}

/// Línea activa en el carrito de Nueva venta (con instantánea del catálogo).
class CartItem {
  const CartItem({
    required this.productId,
    required this.productName,
    required this.sku,
    required this.unit,
    required this.quantityScale,
    required this.unitPriceCents,
    this.unitCostCents,
    required this.availableStockQty,
    required this.quantity,
  });

  factory CartItem.fromProduct(ProductEntity product, {required int quantity}) {
    return CartItem(
      productId: product.id,
      productName: product.name,
      sku: product.sku,
      unit: product.unit,
      quantityScale: product.quantityScale,
      unitPriceCents: product.salePriceCents,
      unitCostCents: product.costPriceCents,
      availableStockQty: product.stockQty,
      quantity: quantity,
    );
  }

  final String productId;
  final String productName;
  final String sku;
  final String unit;
  final int quantityScale;
  final int unitPriceCents;
  final int? unitCostCents;
  final int availableStockQty;
  final int quantity;

  int get subtotalCents => computeLineSubtotalCents(
        unitPriceCents: unitPriceCents,
        quantity: quantity,
        quantityScale: quantityScale,
      );

  int get stepQuantity => quantityScale <= 1 ? 1 : quantityScale;

  CartItem copyWith({
    int? quantity,
    int? availableStockQty,
  }) {
    return CartItem(
      productId: productId,
      productName: productName,
      sku: sku,
      unit: unit,
      quantityScale: quantityScale,
      unitPriceCents: unitPriceCents,
      unitCostCents: unitCostCents,
      availableStockQty: availableStockQty ?? this.availableStockQty,
      quantity: quantity ?? this.quantity,
    );
  }
}

class SaleItemEntity {
  const SaleItemEntity({
    required this.id,
    required this.companyId,
    required this.storeId,
    required this.saleId,
    required this.productId,
    required this.productNameSnapshot,
    required this.skuSnapshot,
    required this.unitSnapshot,
    required this.quantity,
    required this.quantityScale,
    required this.unitPriceCents,
    this.unitCostCents,
    required this.subtotalCents,
  });

  final String id;
  final String companyId;
  final String storeId;
  final String saleId;
  final String productId;
  final String productNameSnapshot;
  final String skuSnapshot;
  final String unitSnapshot;
  final int quantity;
  final int quantityScale;
  final int unitPriceCents;
  final int? unitCostCents;
  final int subtotalCents;
}

class SaleEntity {
  const SaleEntity({
    required this.id,
    required this.companyId,
    required this.storeId,
    required this.createdByUserId,
    this.createdByUserName,
    required this.folio,
    required this.status,
    this.paymentMethod = 'cash',
    required this.totalCents,
    this.notes,
    this.additionalNoteCount = 0,
    this.cancellationReason,
    required this.operationId,
    required this.createdAt,
    this.cancelledAt,
    this.syncedAt,
    this.items = const [],
  });

  final String id;
  final String companyId;
  final String storeId;
  final String createdByUserId;
  final String? createdByUserName;
  final String folio;
  final String status;
  final String paymentMethod;
  final int totalCents;
  final String? notes;
  final int additionalNoteCount;
  int get noteCount =>
      additionalNoteCount + ((notes?.trim().isNotEmpty ?? false) ? 1 : 0);
  final String? cancellationReason;
  final String operationId;
  final DateTime createdAt;
  final DateTime? cancelledAt;
  final DateTime? syncedAt;
  final List<SaleItemEntity> items;
}

class SaleConfirmationReceipt {
  const SaleConfirmationReceipt({
    required this.sale,
    required this.itemCount,
    this.amountPaidCents,
    this.changeCents,
    this.syncedImmediately = false,
  });

  final SaleEntity sale;
  final int itemCount;
  final int? amountPaidCents;
  final int? changeCents;
  final bool syncedImmediately;
}

String formatPaymentMethodLabel(String paymentMethod) =>
    paymentMethod == 'card' ? 'Tarjeta' : 'Efectivo';

class QuickSaleSection {
  const QuickSaleSection({
    required this.id,
    required this.companyId,
    required this.storeId,
    required this.name,
    this.iconEmoji,
    this.sortOrder = 0,
    required this.createdAt,
  });

  final String id;
  final String companyId;
  final String storeId;
  final String name;
  final String? iconEmoji;
  final int sortOrder;
  final DateTime createdAt;

  String get displayLabel {
    final icon = iconEmoji?.trim() ?? '';
    return icon.isEmpty ? name : '$icon $name';
  }
}

class QuickSaleProduct {
  const QuickSaleProduct({
    required this.product,
    this.sectionId,
    this.isQuickSale = false,
    this.isFavorite = false,
    this.appliedCount = 0,
    this.lastAppliedAt,
    this.favoritedAt,
  });

  final ProductEntity product;
  final String? sectionId;
  final bool isQuickSale;
  final bool isFavorite;
  final int appliedCount;
  final DateTime? lastAppliedAt;
  final DateTime? favoritedAt;

  bool get isConfiguredForQuickSale => isQuickSale || sectionId != null;

  bool get hasNoBarcode =>
      product.barcode == null || product.barcode!.trim().isEmpty;
}

final _epochUtc = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

/// Ordena productos de Venta rápida:
/// - Favoritos: conforme se apliquen (más usados / más recientes arriba;
///   luego en orden en que se marcaron favoritos y por nombre).
/// - Otros modos: más aplicados arriba, priorizando productos sin código de barras.
List<QuickSaleProduct> sortQuickSaleProducts(
  Iterable<QuickSaleProduct> items, {
  required bool favoritesOnly,
  bool quickSaleOnly = false,
  bool noBarcodeOnly = false,
  String? sectionId,
}) {
  final filtered = items.where((item) {
    if (!item.product.isActive) return false;
    if (quickSaleOnly && !item.isConfiguredForQuickSale) return false;
    if (favoritesOnly && !item.isFavorite) return false;
    if (noBarcodeOnly && !item.hasNoBarcode) return false;
    if (sectionId != null && item.sectionId != sectionId) {
      return false;
    }
    return true;
  }).toList();

  filtered.sort((a, b) {
    if (favoritesOnly) {
      final countCmp = b.appliedCount.compareTo(a.appliedCount);
      if (countCmp != 0) return countCmp;

      final lastA = a.lastAppliedAt ?? _epochUtc;
      final lastB = b.lastAppliedAt ?? _epochUtc;
      final lastCmp = lastB.compareTo(lastA);
      if (lastCmp != 0) return lastCmp;

      final favA = a.favoritedAt ?? _epochUtc;
      final favB = b.favoritedAt ?? _epochUtc;
      final favCmp = favA.compareTo(favB);
      if (favCmp != 0) return favCmp;

      return a.product.name
          .toLowerCase()
          .compareTo(b.product.name.toLowerCase());
    }

    final countCmp = b.appliedCount.compareTo(a.appliedCount);
    if (countCmp != 0) return countCmp;

    final lastA = a.lastAppliedAt ?? _epochUtc;
    final lastB = b.lastAppliedAt ?? _epochUtc;
    final lastCmp = lastB.compareTo(lastA);
    if (lastCmp != 0) return lastCmp;

    if (a.isFavorite != b.isFavorite) {
      return a.isFavorite ? -1 : 1;
    }
    if (a.hasNoBarcode != b.hasNoBarcode) {
      return a.hasNoBarcode ? -1 : 1;
    }
    return a.product.name.toLowerCase().compareTo(b.product.name.toLowerCase());
  });
  return filtered;
}
