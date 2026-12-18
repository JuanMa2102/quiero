import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:vendo/core/network/api_config.dart';
import 'package:vendo/features/auth/domain/auth_models.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class AuthApiClient {
  AuthApiClient({http.Client? httpClient, String? baseUrl})
      : _client = httpClient ?? http.Client(),
        _baseUrl = (baseUrl ?? ApiConfig.baseUrl).replaceAll(RegExp(r'/$'), '');

  final http.Client _client;
  final String _baseUrl;

  Future<AuthSession> login({
    required String username,
    required String password,
  }) async {
    return _postAuth('/api/v1/auth/login', {
      'username': username,
      'password': password,
    });
  }

  Future<AuthSession> registerCompany({
    required String username,
    required String password,
    required String fullName,
    required String companyName,
    required String initialStoreName,
    String initialStoreCode = 'SUC-01',
  }) async {
    return _postAuth('/api/v1/auth/register-company', {
      'username': username,
      'password': password,
      'full_name': fullName,
      'company_name': companyName,
      'initial_store_name': initialStoreName,
      'initial_store_code': initialStoreCode,
    });
  }

  Future<AuthSession> registerWithInvite({
    required String inviteToken,
    required String username,
    required String password,
    required String fullName,
  }) async {
    return _postAuth('/api/v1/auth/register-invite', {
      'invite_token': inviteToken,
      'username': username,
      'password': password,
      'full_name': fullName,
    });
  }

  Future<AuthSession> refreshSession(String refreshToken) async {
    return _postAuth('/api/v1/auth/refresh', {
      'refresh_token': refreshToken,
    });
  }

  Future<void> logout(String accessToken) async {
    final uri = Uri.parse('$_baseUrl/api/v1/auth/logout');
    await _client.post(
      uri,
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      },
    );
  }

  Future<String> createStaffInvitation({
    required String accessToken,
    required String storeId,
  }) async {
    final response = await _client
        .post(
          Uri.parse('$_baseUrl/api/v1/invitations'),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'company_role': 'staff',
            'store_role': 'cashier',
            'store_ids': [storeId],
            'max_uses': 1,
            'expires_in_hours': 72,
          }),
        )
        .timeout(const Duration(seconds: 12));
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw ApiException(
          'La sesión o los permisos no permiten crear invitaciones.');
    }
    if (response.statusCode != 201) {
      throw ApiException('No se pudo crear la invitación. Inténtalo de nuevo.');
    }
    return (jsonDecode(response.body) as Map<String, dynamic>)['invite_token']
        as String;
  }

  Future<AuthSession> changePassword({
    required String accessToken,
    required String currentPassword,
    required String newPassword,
  }) async {
    return _postAuth(
      '/api/v1/auth/change-password',
      {
        'current_password': currentPassword,
        'new_password': newPassword,
      },
      accessToken: accessToken,
    );
  }

  Future<AuthSession> resetPasswordWithCode({
    required String username,
    required String resetCode,
    required String newPassword,
  }) async {
    return _postAuth('/api/v1/auth/reset-password-with-code', {
      'username': username,
      'reset_code': resetCode,
      'new_password': newPassword,
    });
  }

  Future<List<CompanyMemberSummary>> listCompanyMembers({
    required String accessToken,
  }) async {
    final response = await _client.get(
      Uri.parse('$_baseUrl/api/v1/company/members'),
      headers: {
        'Authorization': 'Bearer $accessToken',
      },
    ).timeout(const Duration(seconds: 12));
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body) as List<dynamic>;
      return decoded
          .cast<Map<String, dynamic>>()
          .map(CompanyMemberSummary.fromJson)
          .toList();
    }
    throw _errorFromResponse(
      response,
      fallback: 'No se pudo consultar al equipo de la empresa.',
    );
  }

  Future<PasswordResetCodeResult> createMemberPasswordResetCode({
    required String accessToken,
    required String userId,
  }) async {
    final response = await _client.post(
      Uri.parse('$_baseUrl/api/v1/company/members/$userId/password-reset'),
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      },
    ).timeout(const Duration(seconds: 12));
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return PasswordResetCodeResult.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }
    throw _errorFromResponse(
      response,
      fallback: 'No se pudo generar el código de recuperación.',
    );
  }

  Future<void> removeCompanyMember({
    required String accessToken,
    required String userId,
  }) async {
    final response = await _client.delete(
      Uri.parse('$_baseUrl/api/v1/company/members/$userId'),
      headers: {
        'Authorization': 'Bearer $accessToken',
      },
    ).timeout(const Duration(seconds: 12));
    if (response.statusCode == 204 ||
        (response.statusCode >= 200 && response.statusCode < 300)) {
      return;
    }
    throw _errorFromResponse(
      response,
      fallback: 'No se pudo eliminar al usuario del equipo.',
    );
  }

  ApiException _errorFromResponse(
    http.Response response, {
    required String fallback,
  }) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final detail = decoded['detail'];
        if (detail is String && detail.trim().isNotEmpty) {
          return ApiException(detail, statusCode: response.statusCode);
        }
        if (detail is List && detail.isNotEmpty) {
          final first = detail.first;
          if (first is Map<String, dynamic> && first['msg'] != null) {
            return ApiException(
              first['msg'].toString(),
              statusCode: response.statusCode,
            );
          }
        }
      }
    } catch (_) {}
    return ApiException(fallback, statusCode: response.statusCode);
  }

  Future<AuthSession> _postAuth(
    String path,
    Map<String, dynamic> body, {
    String? accessToken,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (accessToken != null) 'Authorization': 'Bearer $accessToken',
    };
    final response = await _client
        .post(
          uri,
          headers: headers,
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 12));
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      return AuthSession.fromApiJson(decoded);
    }
    throw _errorFromResponse(response, fallback: 'Error de autenticación.');
  }
}
