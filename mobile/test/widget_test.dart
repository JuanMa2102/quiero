import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendo/app/app.dart';
import 'package:vendo/features/auth/data/auth_api_client.dart';
import 'package:vendo/features/auth/domain/auth_models.dart';
import 'package:vendo/features/auth/presentation/auth_controller.dart';
import 'package:vendo/features/auth/presentation/change_password_screen.dart';
import 'package:vendo/features/auth/presentation/password_recovery_screen.dart';
import 'package:vendo/features/auth/presentation/team_recovery_screen.dart';
import 'package:vendo/features/products/presentation/catalog_controller.dart';
import 'package:vendo/features/products/presentation/product_form_screen.dart';

class _TestMemoryStorage extends FlutterSecureStorage {
  final Map<String, String> _data = {};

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
      _data[key];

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
      _data.remove(key);
    } else {
      _data[key] = value;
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
    _data.remove(key);
  }
}

class _TestAuthStateController extends AuthController {
  _TestAuthStateController(this._initial);
  final AuthSession? _initial;

  @override
  AuthState build() => AuthState(session: _initial);
}

class _FakeRecoveryAuthApi extends AuthApiClient {
  String? lastUsername;
  String? lastResetCode;
  String? lastNewPassword;
  String? lastCurrentPassword;
  String? resetRequestedForUserId;
  String? removedUserId;

  static const sampleSession = AuthSession(
    accessToken: 'new-access-token',
    refreshToken: 'new-refresh-token',
    user: UserProfile(
      id: '33333333-3333-4333-8333-333333333333',
      username: 'cajero1',
      fullName: 'Cajero Uno',
    ),
    company: CompanyProfile(
      id: '11111111-1111-4111-8111-111111111111',
      name: 'Tienda Central',
      slug: 'tienda-central',
      role: 'owner',
    ),
    stores: [
      StoreAccess(
        id: '22222222-2222-4222-8222-222222222222',
        name: 'Matriz',
        code: 'MAT',
        role: 'manager',
      ),
    ],
    activeStoreId: '22222222-2222-4222-8222-222222222222',
  );

  @override
  Future<AuthSession> resetPasswordWithCode({
    required String username,
    required String resetCode,
    required String newPassword,
  }) async {
    lastUsername = username;
    lastResetCode = resetCode;
    lastNewPassword = newPassword;
    return sampleSession;
  }

  @override
  Future<AuthSession> changePassword({
    required String accessToken,
    required String currentPassword,
    required String newPassword,
  }) async {
    lastCurrentPassword = currentPassword;
    lastNewPassword = newPassword;
    return sampleSession;
  }

  @override
  Future<List<CompanyMemberSummary>> listCompanyMembers({
    required String accessToken,
  }) async {
    return const [
      CompanyMemberSummary(
        userId: '33333333-3333-4333-8333-333333333333',
        username: 'cajero1',
        fullName: 'Cajero Uno',
        companyRole: 'owner',
        isActive: true,
        storeIds: ['22222222-2222-4222-8222-222222222222'],
      ),
      CompanyMemberSummary(
        userId: '44444444-4444-4444-8444-444444444444',
        username: 'vendedor1',
        fullName: 'María López',
        companyRole: 'staff',
        isActive: true,
        storeIds: ['22222222-2222-4222-8222-222222222222'],
      ),
    ];
  }

  @override
  Future<PasswordResetCodeResult> createMemberPasswordResetCode({
    required String accessToken,
    required String userId,
  }) async {
    resetRequestedForUserId = userId;
    return PasswordResetCodeResult(
      userId: userId,
      username: 'vendedor1',
      fullName: 'María López',
      resetCode: 'K9M2-P4Q7',
      expiresAt: DateTime.utc(2026, 12, 6, 3, 30),
      expiresInMinutes: 30,
    );
  }

  @override
  Future<void> removeCompanyMember({
    required String accessToken,
    required String userId,
  }) async {
    removedUserId = userId;
  }
}

void main() {
  testWidgets('El código de barras sugiere un SKU y respeta un SKU manual',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        storeCategoriesProvider.overrideWith((_) => Stream.value([]))
      ],
      child:
          const MaterialApp(home: ProductFormScreen(initialBarcode: '000123')),
    ));
    await tester.pumpAndSettle();

    final sku = find.widgetWithText(TextFormField, 'Código interno (SKU) *');
    final barcode =
        find.widgetWithText(TextFormField, 'Código de barras (opcional)');
    String skuText() => tester.widget<TextFormField>(sku).controller!.text;

    expect(skuText(), '000123');
    await tester.enterText(barcode, '000456');
    expect(skuText(), '000456');
    await tester.enterText(sku, 'MZ-100');
    await tester.enterText(barcode, '000789');
    expect(skuText(), 'MZ-100');
  });

  testWidgets('Muestra pantalla de inicio de sesión cuando no hay sesión',
      (tester) async {
    await tester.pumpWidget(const ProviderScope(child: VendoApp()));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FilledButton, 'Iniciar sesión'), findsOneWidget);
    expect(find.text('¿Olvidaste tu contraseña?'), findsOneWidget);
    expect(find.text('Crear cuenta o usar invitación'), findsOneWidget);
  });

  testWidgets(
      'PasswordRecoveryScreen envía usuario, código temporal y nueva contraseña',
      (tester) async {
    final fakeApi = _FakeRecoveryAuthApi();
    final container = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(_TestMemoryStorage()),
        authApiClientProvider.overrideWithValue(fakeApi),
        authControllerProvider
            .overrideWith(() => _TestAuthStateController(null)),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: PasswordRecoveryScreen(initialUsername: 'vendedor1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Código temporal'),
      'K9M2-P4Q7',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nueva contraseña'),
      'ClaveNueva2026!',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirmar nueva contraseña'),
      'ClaveNueva2026!',
    );
    await tester
        .tap(find.widgetWithText(FilledButton, 'Restablecer e ingresar'));
    await tester.pumpAndSettle();

    expect(fakeApi.lastUsername, 'vendedor1');
    expect(fakeApi.lastResetCode, 'K9M2-P4Q7');
    expect(fakeApi.lastNewPassword, 'ClaveNueva2026!');
    expect(container.read(authControllerProvider).isAuthenticated, isTrue);
  });

  testWidgets(
      'TeamRecoveryScreen genera código temporal y ChangePasswordScreen actualiza clave',
      (tester) async {
    final fakeApi = _FakeRecoveryAuthApi();
    final container = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(_TestMemoryStorage()),
        authApiClientProvider.overrideWithValue(fakeApi),
        authControllerProvider.overrideWith(
          () => _TestAuthStateController(_FakeRecoveryAuthApi.sampleSession),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: TeamRecoveryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('María López'), findsOneWidget);
    await tester.tap(find.text('Generar código'));
    await tester.pumpAndSettle();

    expect(fakeApi.resetRequestedForUserId,
        '44444444-4444-4444-8444-444444444444');
    expect(find.text('K9M2-P4Q7'), findsOneWidget);

    Navigator.of(tester.element(find.text('K9M2-P4Q7'))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    expect(find.text('Eliminar a María López'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
    await tester.pumpAndSettle();

    expect(fakeApi.removedUserId, '44444444-4444-4444-8444-444444444444');
    expect(find.text('María López'), findsNothing);
  });

  testWidgets('ChangePasswordScreen actualiza la contraseña actual',
      (tester) async {
    final fakeApi = _FakeRecoveryAuthApi();
    final container = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(_TestMemoryStorage()),
        authApiClientProvider.overrideWithValue(fakeApi),
        authControllerProvider.overrideWith(
          () => _TestAuthStateController(_FakeRecoveryAuthApi.sampleSession),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const ChangePasswordScreen(),
                  ),
                ),
                child: const Text('Ir a cambiar'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Ir a cambiar'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Contraseña actual'),
      'ClaveActual2026!',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nueva contraseña'),
      'ClaveActualizada99!',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirmar nueva contraseña'),
      'ClaveActualizada99!',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Guardar contraseña'));
    await tester.pumpAndSettle();

    expect(fakeApi.lastCurrentPassword, 'ClaveActual2026!');
    expect(fakeApi.lastNewPassword, 'ClaveActualizada99!');
  });

  testWidgets(
      'Botón de SKU aleatorio se activa solo cuando Nombre tiene texto y rellena el SKU',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        storeCategoriesProvider.overrideWith((_) => Stream.value([]))
      ],
      child: const MaterialApp(home: ProductFormScreen()),
    ));
    await tester.pumpAndSettle();

    final buttonFinder = find.byKey(const Key('generate-sku-button'));
    expect(buttonFinder, findsOneWidget);
    expect(tester.widget<IconButton>(buttonFinder).onPressed, isNull);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nombre *'),
      'Café Bienestar',
    );
    await tester.pump();

    expect(tester.widget<IconButton>(buttonFinder).onPressed, isNotNull);
    await tester.tap(buttonFinder);
    await tester.pump();

    final skuCtrl = tester
        .widget<TextFormField>(
          find.widgetWithText(TextFormField, 'Código interno (SKU) *'),
        )
        .controller!;
    expect(skuCtrl.text, matches(RegExp(r'^CAB-\d{6}$')));
  });
}
