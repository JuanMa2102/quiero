import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:vendo/core/network/api_config.dart';
import 'package:vendo/features/auth/data/auth_api_client.dart';
import 'package:vendo/features/products/domain/catalog_models.dart';

class SyncPushOutcome {
  const SyncPushOutcome({
    required this.operationId,
    required this.entityType,
    required this.entityId,
    required this.status,
    this.error,
    this.category,
    this.product,
    this.sale,
    this.products = const [],
    this.quickSaleSection,
    this.quickSaleProduct,
    this.quickSaleFavorite,
  });

  final String operationId;
  final String entityType;
  final String entityId;
  final String status;
  final String? error;
  final CategoryEntity? category;
  final ProductEntity? product;
  final Map<String, dynamic>? sale;
  final List<ProductEntity> products;
  final Map<String, dynamic>? quickSaleSection;
  final Map<String, dynamic>? quickSaleProduct;
  final Map<String, dynamic>? quickSaleFavorite;

  factory SyncPushOutcome.fromJson(Map<String, dynamic> json) {
    final productsJson = (json['products'] as List<dynamic>? ?? <dynamic>[])
        .cast<Map<String, dynamic>>();
    return SyncPushOutcome(
      operationId: json['operation_id'] as String,
      entityType: json['entity_type'] as String,
      entityId: json['entity_id'] as String,
      status: json['status'] as String,
      error: json['error'] as String?,
      sale: json['sale'] as Map<String, dynamic>?,
      category: json['category'] != null
          ? CategoryEntity.fromJson(json['category'] as Map<String, dynamic>)
          : null,
      product: json['product'] != null
          ? ProductEntity.fromJson(json['product'] as Map<String, dynamic>)
          : null,
      products: productsJson.map(ProductEntity.fromJson).toList(),
      quickSaleSection: json['quick_sale_section'] as Map<String, dynamic>?,
      quickSaleProduct: json['quick_sale_product'] as Map<String, dynamic>?,
      quickSaleFavorite: json['quick_sale_favorite'] as Map<String, dynamic>?,
    );
  }
}

class SyncPullPayload {
  const SyncPullPayload({
    required this.serverTime,
    required this.categories,
    required this.products,
    this.sales = const [],
    this.quickSaleSections = const [],
    this.quickSaleProducts = const [],
    this.quickSaleUserFavorites = const [],
  });

  final DateTime serverTime;
  final List<CategoryEntity> categories;
  final List<ProductEntity> products;
  final List<Map<String, dynamic>> sales;
  final List<Map<String, dynamic>> quickSaleSections;
  final List<Map<String, dynamic>> quickSaleProducts;
  final List<Map<String, dynamic>> quickSaleUserFavorites;

  factory SyncPullPayload.fromJson(Map<String, dynamic> json) {
    final cats = (json['categories'] as List<dynamic>? ?? <dynamic>[])
        .cast<Map<String, dynamic>>()
        .map(CategoryEntity.fromJson)
        .toList();
    final prods = (json['products'] as List<dynamic>? ?? <dynamic>[])
        .cast<Map<String, dynamic>>()
        .map(ProductEntity.fromJson)
        .toList();
    final sales = (json['sales'] as List<dynamic>? ?? <dynamic>[])
        .cast<Map<String, dynamic>>();
    final quickSections =
        (json['quick_sale_sections'] as List<dynamic>? ?? <dynamic>[])
            .cast<Map<String, dynamic>>();
    final quickProducts =
        (json['quick_sale_products'] as List<dynamic>? ?? <dynamic>[])
            .cast<Map<String, dynamic>>();
    final quickFavorites =
        (json['quick_sale_user_favorites'] as List<dynamic>? ?? <dynamic>[])
            .cast<Map<String, dynamic>>();
    return SyncPullPayload(
      serverTime: DateTime.parse(json['server_time'] as String).toUtc(),
      categories: cats,
      products: prods,
      sales: sales,
      quickSaleSections: quickSections,
      quickSaleProducts: quickProducts,
      quickSaleUserFavorites: quickFavorites,
    );
  }
}

class CatalogSyncApi {
  CatalogSyncApi({http.Client? httpClient, String? baseUrl})
      : _client = httpClient ?? http.Client(),
        _baseUrl = (baseUrl ?? ApiConfig.baseUrl).replaceAll(RegExp(r'/$'), '');

  final http.Client _client;
  final String _baseUrl;

  Future<bool> isServerReachable() async {
    try {
      final uri = Uri.parse('$_baseUrl/health').replace(queryParameters: {
        't': DateTime.now().millisecondsSinceEpoch.toString(),
      });
      final response =
          await _client.get(uri).timeout(const Duration(seconds: 5));
      return response.statusCode == 200 &&
          (jsonDecode(response.body) as Map<String, dynamic>)['status'] == 'ok';
    } catch (_) {
      return false;
    }
  }

  Future<List<SyncPushOutcome>> pushMutations({
    required String accessToken,
    required String storeId,
    required List<Map<String, dynamic>> mutations,
  }) async {
    final uri = Uri.parse('$_baseUrl/api/v1/stores/$storeId/sync/push');
    final response = await _client
        .post(
          uri,
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'mutations': mutations}),
        )
        .timeout(const Duration(seconds: 25));
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final results = (decoded['results'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(SyncPushOutcome.fromJson)
          .toList();
      return results;
    }
    throw ApiException(
      decoded['detail']?.toString() ?? 'Error al subir cambios.',
      statusCode: response.statusCode,
    );
  }

  Future<List<Map<String, dynamic>>> pullRecentSales({
    required String accessToken,
    required String storeId,
  }) async {
    final uri = Uri.parse('$_baseUrl/api/v1/stores/$storeId/sales')
        .replace(queryParameters: {'limit': '200'});
    final response = await _client.get(uri, headers: {
      'Authorization': 'Bearer $accessToken',
    }).timeout(const Duration(seconds: 25));
    if (response.statusCode != 200) {
      throw ApiException('No se pudo descargar el historial.',
          statusCode: response.statusCode);
    }
    return (jsonDecode(response.body) as List).cast<Map<String, dynamic>>();
  }

  Future<SyncPullPayload> pullDelta({
    required String accessToken,
    required String storeId,
    DateTime? since,
    DateTime? salesSince,
    bool includeAllSales = false,
  }) async {
    final baseUri = Uri.parse('$_baseUrl/api/v1/stores/$storeId/sync/pull');
    final params = <String, String>{};
    if (since != null) {
      params['since'] = since.toUtc().toIso8601String();
    }
    if (includeAllSales) {
      params['include_all_sales'] = 'true';
    } else if (salesSince != null) {
      params['sales_since'] = salesSince.toUtc().toIso8601String();
    }
    final uri =
        params.isNotEmpty ? baseUri.replace(queryParameters: params) : baseUri;
    final response = await _client.get(
      uri,
      headers: {'Authorization': 'Bearer $accessToken'},
    ).timeout(const Duration(seconds: 25));
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return SyncPullPayload.fromJson(decoded);
    }
    throw ApiException(
      decoded['detail']?.toString() ?? 'Error al descargar catálogo.',
      statusCode: response.statusCode,
    );
  }
}
