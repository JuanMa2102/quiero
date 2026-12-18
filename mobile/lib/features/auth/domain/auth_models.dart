/// Modelos de dominio para sesión autenticada, empresa y tiendas asignadas.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.username,
    required this.fullName,
    this.email,
  });

  final String id;
  final String username;
  final String fullName;
  final String? email;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      username: json['username'] as String,
      fullName: json['full_name'] as String,
      email: json['email'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'full_name': fullName,
        'email': email,
      };
}

class CompanyProfile {
  const CompanyProfile({
    required this.id,
    required this.name,
    required this.slug,
    required this.role,
  });

  final String id;
  final String name;
  final String slug;
  final String role;

  factory CompanyProfile.fromJson(Map<String, dynamic> json) {
    return CompanyProfile(
      id: json['id'] as String,
      name: json['name'] as String,
      slug: json['slug'] as String,
      role: json['role'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'slug': slug,
        'role': role,
      };
}

class StoreAccess {
  const StoreAccess({
    required this.id,
    required this.name,
    required this.code,
    required this.role,
    this.address,
  });

  final String id;
  final String name;
  final String code;
  final String role;
  final String? address;

  factory StoreAccess.fromJson(Map<String, dynamic> json) {
    return StoreAccess(
      id: json['id'] as String,
      name: json['name'] as String,
      code: json['code'] as String,
      role: json['role'] as String,
      address: json['address'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'code': code,
        'role': role,
        'address': address,
      };
}

class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
    required this.company,
    required this.stores,
    this.activeStoreId,
    this.isOfflineCached = false,
  });

  final String accessToken;
  final String refreshToken;
  final UserProfile user;
  final CompanyProfile company;
  final List<StoreAccess> stores;
  final String? activeStoreId;
  final bool isOfflineCached;

  StoreAccess? get activeStore {
    if (stores.isEmpty) return null;
    if (activeStoreId == null) return stores.length == 1 ? stores.first : null;
    for (final store in stores) {
      if (store.id == activeStoreId) return store;
    }
    return null;
  }

  AuthSession copyWith({
    String? accessToken,
    String? refreshToken,
    List<StoreAccess>? stores,
    String? activeStoreId,
    bool clearActiveStore = false,
    bool? isOfflineCached,
  }) {
    return AuthSession(
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      user: user,
      company: company,
      stores: stores ?? this.stores,
      activeStoreId:
          clearActiveStore ? null : (activeStoreId ?? this.activeStoreId),
      isOfflineCached: isOfflineCached ?? this.isOfflineCached,
    );
  }

  factory AuthSession.fromApiJson(Map<String, dynamic> json) {
    final storesJson = (json['stores'] as List<dynamic>? ?? <dynamic>[])
        .cast<Map<String, dynamic>>();
    final stores = storesJson.map(StoreAccess.fromJson).toList();
    return AuthSession(
      accessToken: json['access_token'] as String,
      refreshToken: json['refresh_token'] as String,
      user: UserProfile.fromJson(json['user'] as Map<String, dynamic>),
      company: CompanyProfile.fromJson(json['company'] as Map<String, dynamic>),
      stores: stores,
      activeStoreId: stores.length == 1 ? stores.first.id : null,
    );
  }

  Map<String, dynamic> toStorageJson() => {
        'access_token': accessToken,
        'refresh_token': refreshToken,
        'user': user.toJson(),
        'company': company.toJson(),
        'stores': stores.map((s) => s.toJson()).toList(),
        'active_store_id': activeStoreId,
      };

  factory AuthSession.fromStorageJson(Map<String, dynamic> json) {
    final storesJson = (json['stores'] as List<dynamic>? ?? <dynamic>[])
        .cast<Map<String, dynamic>>();
    return AuthSession(
      accessToken: json['access_token'] as String,
      refreshToken: json['refresh_token'] as String,
      user: UserProfile.fromJson(json['user'] as Map<String, dynamic>),
      company: CompanyProfile.fromJson(json['company'] as Map<String, dynamic>),
      stores: storesJson.map(StoreAccess.fromJson).toList(),
      activeStoreId: json['active_store_id'] as String?,
      isOfflineCached: true,
    );
  }
}

class CompanyMemberSummary {
  const CompanyMemberSummary({
    required this.userId,
    required this.username,
    required this.fullName,
    required this.companyRole,
    required this.isActive,
    required this.storeIds,
  });

  final String userId;
  final String username;
  final String fullName;
  final String companyRole;
  final bool isActive;
  final List<String> storeIds;

  factory CompanyMemberSummary.fromJson(Map<String, dynamic> json) {
    return CompanyMemberSummary(
      userId: json['user_id'] as String,
      username: json['username'] as String,
      fullName: json['full_name'] as String,
      companyRole: json['company_role'] as String,
      isActive: json['is_active'] as bool? ?? true,
      storeIds: (json['store_ids'] as List<dynamic>? ?? <dynamic>[])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class PasswordResetCodeResult {
  const PasswordResetCodeResult({
    required this.userId,
    required this.username,
    required this.fullName,
    required this.resetCode,
    required this.expiresAt,
    required this.expiresInMinutes,
  });

  final String userId;
  final String username;
  final String fullName;
  final String resetCode;
  final DateTime expiresAt;
  final int expiresInMinutes;

  factory PasswordResetCodeResult.fromJson(Map<String, dynamic> json) {
    return PasswordResetCodeResult(
      userId: json['user_id'] as String,
      username: json['username'] as String,
      fullName: json['full_name'] as String,
      resetCode: json['reset_code'] as String,
      expiresAt: DateTime.parse(json['expires_at'] as String).toUtc(),
      expiresInMinutes: (json['expires_in_minutes'] as num).toInt(),
    );
  }
}
