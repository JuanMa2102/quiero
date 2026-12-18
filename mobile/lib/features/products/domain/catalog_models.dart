import 'dart:math';

import 'package:intl/intl.dart';

final _mxnCurrencyFormat = NumberFormat.currency(
  locale: 'es_MX',
  symbol: r'$',
  decimalDigits: 2,
);

/// Formatea centavos enteros a moneda MXN (ej. 15600 -> "$156.00").
String formatCentsMxn(int cents) {
  return _mxnCurrencyFormat.format(cents / 100.0);
}

/// Convierte un texto decimal (ej. "156.50") a centavos enteros sin usar double en cálculos.
int? parseMxnToCents(String raw) {
  final cleaned = raw.trim().replaceAll(',', '');
  if (cleaned.isEmpty) return null;
  final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(cleaned);
  if (match == null) return null;
  final whole = int.parse(match.group(1)!);
  final fracRaw = match.group(2) ?? '';
  final frac = int.parse(fracRaw.padRight(2, '0'));
  return whole * 100 + frac;
}

/// Formatea una cantidad entera escalada según la unidad del producto.
String formatScaledQuantity(int qty, int scale, String unit) {
  if (scale <= 1) {
    return '$qty $unit';
  }
  final sign = qty < 0 ? '-' : '';
  final absQty = qty.abs();
  final whole = absQty ~/ scale;
  final frac = (absQty % scale).toString().padLeft(3, '0');
  return '$sign$whole.$frac $unit';
}

/// Convierte texto de cantidad a entero escalado (scale=1 o scale=1000 para kg).
int? parseScaledQuantity(String raw, int scale) {
  final cleaned = raw.trim().replaceAll(',', '');
  if (cleaned.isEmpty) return null;
  if (scale <= 1) {
    final v = int.tryParse(cleaned);
    return (v != null && v >= 0) ? v : null;
  }
  final match = RegExp(r'^(\d+)(?:\.(\d{1,3}))?$').firstMatch(cleaned);
  if (match == null) return null;
  final whole = int.parse(match.group(1)!);
  final fracRaw = match.group(2) ?? '';
  final frac = int.parse(fracRaw.padRight(3, '0'));
  return whole * scale + frac;
}

String normalizeSku(String raw) => raw.trim().toUpperCase();

String _stripDiacriticsUpper(String input) {
  const map = {
    'Á': 'A',
    'À': 'A',
    'Ä': 'A',
    'Â': 'A',
    'É': 'E',
    'È': 'E',
    'Ë': 'E',
    'Ê': 'E',
    'Í': 'I',
    'Ì': 'I',
    'Ï': 'I',
    'Î': 'I',
    'Ó': 'O',
    'Ò': 'O',
    'Ö': 'O',
    'Ô': 'O',
    'Ú': 'U',
    'Ù': 'U',
    'Ü': 'U',
    'Û': 'U',
    'Ñ': 'N',
  };
  final buffer = StringBuffer();
  for (final rune in input.toUpperCase().runes) {
    final ch = String.fromCharCode(rune);
    buffer.write(map[ch] ?? ch);
  }
  return buffer.toString();
}

/// Genera un SKU corto y legible usando iniciales del nombre y 6 dígitos aleatorios.
String generateRandomSkuFromName(String productName, {Random? random}) {
  final cleaned = _stripDiacriticsUpper(productName);
  final words =
      cleaned.split(RegExp(r'[^A-Z0-9]+')).where((w) => w.isNotEmpty).toList();

  var prefix = '';
  if (words.isEmpty) {
    prefix = 'PRD';
  } else if (words.length == 1) {
    final w = words.first;
    prefix = w.length >= 3 ? w.substring(0, 3) : w;
  } else if (words.length == 2) {
    final w1 = words[0];
    final w2 = words[1];
    prefix = '${w1.length >= 2 ? w1.substring(0, 2) : w1}${w2[0]}';
  } else {
    prefix = '${words[0][0]}${words[1][0]}${words[2][0]}';
  }

  final rng = random ?? Random();
  // Combina entropía aleatoria y microsegundos del reloj para evitar colisiones offline.
  final entropy =
      (DateTime.now().microsecondsSinceEpoch ^ rng.nextInt(1000000)) % 900000;
  final digits = (100000 + entropy).toString().padLeft(6, '0');
  return '$prefix-$digits';
}

String? normalizeBarcode(String? raw) {
  if (raw == null) return null;
  final trimmed = raw.trim();
  return trimmed.isEmpty ? null : trimmed;
}

class CategoryEntity {
  const CategoryEntity({
    required this.id,
    required this.companyId,
    required this.storeId,
    required this.name,
    required this.version,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String companyId;
  final String storeId;
  final String name;
  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  factory CategoryEntity.fromJson(Map<String, dynamic> json) {
    return CategoryEntity(
      id: json['id'] as String,
      companyId: json['company_id'] as String,
      storeId: json['store_id'] as String,
      name: json['name'] as String,
      version: json['version'] as int,
      createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
      updatedAt: DateTime.parse(json['updated_at'] as String).toUtc(),
      deletedAt: json['deleted_at'] != null
          ? DateTime.parse(json['deleted_at'] as String).toUtc()
          : null,
    );
  }
}

class ProductEntity {
  const ProductEntity({
    required this.id,
    required this.companyId,
    required this.storeId,
    this.categoryId,
    required this.name,
    required this.sku,
    this.barcode,
    required this.unit,
    required this.quantityScale,
    required this.salePriceCents,
    this.costPriceCents,
    required this.stockQty,
    this.minStockQty,
    required this.needsStockReview,
    required this.isActive,
    required this.version,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String companyId;
  final String storeId;
  final String? categoryId;
  final String name;
  final String sku;
  final String? barcode;
  final String unit;
  final int quantityScale;
  final int salePriceCents;
  final int? costPriceCents;
  final int stockQty;
  final int? minStockQty;
  final bool needsStockReview;
  final bool isActive;
  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isLowStock => minStockQty != null && stockQty <= minStockQty!;

  factory ProductEntity.fromJson(Map<String, dynamic> json) {
    return ProductEntity(
      id: json['id'] as String,
      companyId: json['company_id'] as String,
      storeId: json['store_id'] as String,
      categoryId: json['category_id'] as String?,
      name: json['name'] as String,
      sku: json['sku'] as String,
      barcode: json['barcode'] as String?,
      unit: json['unit'] as String,
      quantityScale: json['quantity_scale'] as int,
      salePriceCents: json['sale_price_cents'] as int,
      costPriceCents: json['cost_price_cents'] as int?,
      stockQty: json['stock_qty'] as int,
      minStockQty: json['min_stock_qty'] as int?,
      needsStockReview: json['needs_stock_review'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? true,
      version: json['version'] as int,
      createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
      updatedAt: DateTime.parse(json['updated_at'] as String).toUtc(),
    );
  }
}
