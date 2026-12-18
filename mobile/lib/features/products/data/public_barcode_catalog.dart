import 'dart:convert';

import 'package:http/http.dart' as http;

class BarcodeSuggestion {
  const BarcodeSuggestion(this.name, this.presentation, this.source);

  final String? name;
  final String? presentation;
  final String source;

  String? get suggestedName {
    final base = name;
    final size = presentation;
    if (base == null || size == null) return base;
    final compactSize = size.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    final compactName = base.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    final alreadyIncluded = RegExp(
      '(?:^|[^0-9.,])${RegExp.escape(compactSize)}' r'(?:$|[^a-z0-9])',
    ).hasMatch(compactName);
    return alreadyIncluded ? base : '$base · $size';
  }
}

class PublicBarcodeCatalog {
  const PublicBarcodeCatalog();

  static bool supports(String code) =>
      RegExp(r'^(?:\d{8}|\d{12,14})$').hasMatch(code);

  Future<BarcodeSuggestion?> lookup(String code) async {
    final client = http.Client();
    try {
      final uri =
          Uri.https('world.openfoodfacts.org', '/api/v3/product/$code', {
        'product_type': 'all',
        'lc': 'es',
        'cc': 'mx',
        'fields': 'product_name,product_name_es,quantity,product_type',
      });
      final response = await client.get(uri, headers: {
        'Accept': 'application/json',
        'User-Agent': 'Quiero/1.0 (https://quiero.eben.mx)',
      }).timeout(const Duration(seconds: 5));
      if (response.statusCode == 404) return null;
      if (response.statusCode != 200) {
        throw const FormatException('Respuesta del catálogo no disponible');
      }
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is! Map<String, dynamic> ||
          body['product'] is! Map<String, dynamic>) {
        throw const FormatException('Ficha del catálogo no disponible');
      }
      final product = body['product'] as Map<String, dynamic>;
      final source = switch (product['product_type']) {
        'beauty' => 'Open Beauty Facts',
        'petfood' => 'Open Pet Food Facts',
        'product' => 'Open Products Facts',
        _ => 'Open Food Facts',
      };
      return BarcodeSuggestion(
        _text(product['product_name_es']) ?? _text(product['product_name']),
        _text(product['quantity']),
        source,
      );
    } finally {
      client.close();
    }
  }

  String? _text(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim().replaceAll(RegExp(r'\s+'), ' ');
    return trimmed.isEmpty ? null : trimmed;
  }
}
