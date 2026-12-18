import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:vendo/features/auth/data/auth_api_client.dart';
import 'package:vendo/features/auth/domain/auth_models.dart';

const _kSessionStorageKey = 'vendo_auth_session_v1';

final authApiClientProvider = Provider<AuthApiClient>((ref) => AuthApiClient());

final secureStorageProvider = Provider<FlutterSecureStorage>(
  (ref) => const FlutterSecureStorage(),
);

class AuthState {
  const AuthState({
    this.session,
    this.isLoading = false,
    this.errorMessage,
  });

  final AuthSession? session;
  final bool isLoading;
  final String? errorMessage;

  bool get isAuthenticated => session != null;
  bool get hasSelectedStore => session?.activeStore != null;

  AuthState copyWith({
    AuthSession? session,
    bool clearSession = false,
    bool? isLoading,
    String? errorMessage,
  }) {
    return AuthState(
      session: clearSession ? null : (session ?? this.session),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

class AuthController extends Notifier<AuthState> {
  Future<AuthSession?>? _refreshInFlight;

  @override
  AuthState build() {
    Future.microtask(_restoreCachedSession);
    return const AuthState();
  }

  Future<void> _restoreCachedSession() async {
    try {
      final raw =
          await ref.read(secureStorageProvider).read(key: _kSessionStorageKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      state = state.copyWith(session: AuthSession.fromStorageJson(decoded));
    } catch (_) {
      // Si el almacenamiento local está corrupto, iniciar sin sesión.
    }
  }

  Future<void> _persistSession(AuthSession session) async {
    await ref.read(secureStorageProvider).write(
          key: _kSessionStorageKey,
          value: jsonEncode(session.toStorageJson()),
        );
  }

  /// Renueva el access/refresh token sin perder la tienda seleccionada.
  /// Comparte una sola petición en vuelo para no reutilizar un refresh token rotado.
  Future<AuthSession?> refreshSessionIfPossible() {
    final inFlight = _refreshInFlight;
    if (inFlight != null) return inFlight;

    final future = _performRefresh();
    _refreshInFlight = future;
    future.whenComplete(() {
      if (identical(_refreshInFlight, future)) {
        _refreshInFlight = null;
      }
    });
    return future;
  }

  Future<AuthSession?> _performRefresh() async {
    final current = state.session;
    if (current == null || current.refreshToken.trim().isEmpty) return null;

    try {
      final fresh = await ref
          .read(authApiClientProvider)
          .refreshSession(current.refreshToken);
      final preservedStoreId =
          fresh.stores.any((s) => s.id == current.activeStoreId)
              ? current.activeStoreId
              : fresh.activeStoreId;
      final updated = fresh.copyWith(
        activeStoreId: preservedStoreId,
        clearActiveStore: preservedStoreId == null,
        isOfflineCached: false,
      );
      await _persistSession(updated);
      state = state.copyWith(session: updated, errorMessage: null);
      return updated;
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        await ref.read(secureStorageProvider).delete(key: _kSessionStorageKey);
        state = AuthState(errorMessage: e.message);
      }
      return null;
    } catch (_) {
      // Error de red/offline: conservar la sesión cacheada.
      return null;
    }
  }

  Future<bool> login({
    required String username,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final session = await ref
          .read(authApiClientProvider)
          .login(username: username, password: password);
      await _persistSession(session);
      state = AuthState(session: session);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> registerCompany({
    required String username,
    required String password,
    required String fullName,
    required String companyName,
    required String initialStoreName,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final session = await ref.read(authApiClientProvider).registerCompany(
            username: username,
            password: password,
            fullName: fullName,
            companyName: companyName,
            initialStoreName: initialStoreName,
          );
      await _persistSession(session);
      state = AuthState(session: session);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> registerWithInvite({
    required String inviteInput,
    required String username,
    required String password,
    required String fullName,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final token = _extractInviteToken(inviteInput);
      final session = await ref.read(authApiClientProvider).registerWithInvite(
            inviteToken: token,
            username: username,
            password: password,
            fullName: fullName,
          );
      await _persistSession(session);
      state = AuthState(session: session);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> resetPasswordWithCode({
    required String username,
    required String resetCode,
    required String newPassword,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final session =
          await ref.read(authApiClientProvider).resetPasswordWithCode(
                username: username,
                resetCode: resetCode,
                newPassword: newPassword,
              );
      await _persistSession(session);
      state = AuthState(session: session);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final current = state.session;
    if (current == null) return 'Inicia sesión nuevamente.';
    try {
      Future<AuthSession> callApi(String token) {
        return ref.read(authApiClientProvider).changePassword(
              accessToken: token,
              currentPassword: currentPassword,
              newPassword: newPassword,
            );
      }

      AuthSession fresh;
      try {
        fresh = await callApi(current.accessToken);
      } on ApiException catch (e) {
        // 401 aquí puede venir de contraseña actual incorrecta o token vencido:
        // solo intentamos refrescar si es distinto al mensaje explícito de clave actual.
        if (e.statusCode != 401 || e.message.contains('actual es incorrecta')) {
          rethrow;
        }
        final refreshed = await refreshSessionIfPossible();
        if (refreshed == null) rethrow;
        fresh = await callApi(refreshed.accessToken);
      }

      final preservedStoreId =
          fresh.stores.any((s) => s.id == current.activeStoreId)
              ? current.activeStoreId
              : fresh.activeStoreId;
      final updated = fresh.copyWith(
        activeStoreId: preservedStoreId,
        clearActiveStore: preservedStoreId == null,
      );
      await _persistSession(updated);
      state = state.copyWith(session: updated, errorMessage: null);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'No se pudo conectar con el servidor. Revisa tu conexión.';
    }
  }

  Future<List<CompanyMemberSummary>> fetchCompanyMembers() async {
    final session = state.session;
    if (session == null) {
      throw ApiException('Sesión no iniciada.', statusCode: 401);
    }
    try {
      return await ref
          .read(authApiClientProvider)
          .listCompanyMembers(accessToken: session.accessToken);
    } on ApiException catch (e) {
      if (e.statusCode != 401) rethrow;
      final refreshed = await refreshSessionIfPossible();
      if (refreshed == null) rethrow;
      return ref
          .read(authApiClientProvider)
          .listCompanyMembers(accessToken: refreshed.accessToken);
    }
  }

  Future<PasswordResetCodeResult> createMemberPasswordResetCode(
    String userId,
  ) async {
    final session = state.session;
    if (session == null) {
      throw ApiException('Sesión no iniciada.', statusCode: 401);
    }
    try {
      return await ref
          .read(authApiClientProvider)
          .createMemberPasswordResetCode(
            accessToken: session.accessToken,
            userId: userId,
          );
    } on ApiException catch (e) {
      if (e.statusCode != 401) rethrow;
      final refreshed = await refreshSessionIfPossible();
      if (refreshed == null) rethrow;
      return ref.read(authApiClientProvider).createMemberPasswordResetCode(
            accessToken: refreshed.accessToken,
            userId: userId,
          );
    }
  }

  Future<void> removeCompanyMember(String userId) async {
    final session = state.session;
    if (session == null) {
      throw ApiException('Sesión no iniciada.', statusCode: 401);
    }
    try {
      await ref.read(authApiClientProvider).removeCompanyMember(
            accessToken: session.accessToken,
            userId: userId,
          );
    } on ApiException catch (e) {
      if (e.statusCode != 401) rethrow;
      final refreshed = await refreshSessionIfPossible();
      if (refreshed == null) rethrow;
      await ref.read(authApiClientProvider).removeCompanyMember(
            accessToken: refreshed.accessToken,
            userId: userId,
          );
    }
  }

  Future<void> selectStore(String storeId) async {
    final current = state.session;
    if (current == null) return;
    final updated = current.copyWith(activeStoreId: storeId);
    await _persistSession(updated);
    state = state.copyWith(session: updated, errorMessage: null);
  }

  Future<void> clearActiveStore() async {
    final current = state.session;
    if (current == null) return;
    final updated = current.copyWith(clearActiveStore: true);
    await _persistSession(updated);
    state = state.copyWith(session: updated, errorMessage: null);
  }

  Future<void> logout() async {
    final token = state.session?.accessToken;
    state = const AuthState();
    await ref.read(secureStorageProvider).delete(key: _kSessionStorageKey);
    if (token != null) {
      try {
        await ref.read(authApiClientProvider).logout(token);
      } catch (_) {
        // Offline logout: la sesión local ya quedó limpia.
      }
    }
  }

  String _extractInviteToken(String raw) {
    final trimmed = raw.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.queryParameters.containsKey('token')) {
      return uri.queryParameters['token']!.trim();
    }
    return trimmed;
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
