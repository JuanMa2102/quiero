import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:vendo/app/theme/vendo_theme.dart';
import 'package:vendo/core/database/vendo_database.dart';
import 'package:vendo/features/auth/domain/auth_models.dart';
import 'package:vendo/features/auth/presentation/auth_controller.dart';
import 'package:vendo/features/products/data/catalog_repository.dart';
import 'package:vendo/features/products/data/catalog_sync_api.dart';
import 'package:vendo/features/products/presentation/catalog_controller.dart';
import 'package:vendo/features/sales/presentation/new_sale_screen.dart';
import 'package:vendo/features/sales/presentation/sales_controller.dart';
import 'package:vendo/features/scanner/presentation/barcode_scanner_screen.dart';

class _TestAuthController extends AuthController {
  _TestAuthController(this._session);

  final AuthSession _session;

  @override
  AuthState build() => AuthState(session: _session);
}

class _TestCamera extends MobileScannerPlatform {
  _TestCamera({
    Future<MobileScannerViewAttributes> Function(StartOptions options)? onStart,
  }) : _onStart = onStart;

  static const previewKey = ValueKey('camera-preview');
  final Future<MobileScannerViewAttributes> Function(StartOptions options)?
      _onStart;
  final List<StartOptions> startCalls = <StartOptions>[];

  @override
  Stream<BarcodeCapture?> get barcodesStream => const Stream.empty();

  @override
  Stream<TorchState> get torchStateStream => const Stream.empty();

  @override
  Stream<double> get zoomScaleStateStream => const Stream.empty();

  @override
  Widget buildCameraView() => const ColoredBox(
        key: previewKey,
        color: Colors.deepOrange,
      );

  @override
  Future<MobileScannerViewAttributes> start(StartOptions options) async {
    startCalls.add(options);
    if (_onStart != null) {
      return _onStart(options);
    }
    return MobileScannerViewAttributes(
      cameraDirection: options.cameraDirection,
      currentTorchMode: TorchState.off,
      size: const Size(480, 640),
    );
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Ventas muestra la cámara y deja visible Ir a cobrar', (
    tester,
  ) async {
    final previous = MobileScannerPlatform.instance;
    MobileScannerPlatform.instance = _TestCamera();
    addTearDown(() => MobileScannerPlatform.instance = previous);
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildVendoLightTheme(),
          home: const BarcodeScannerScreen(continuousSales: true),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scanner = find.byType(MobileScanner);
    expect(find.byKey(_TestCamera.previewKey), findsOneWidget);
    expect(tester.getSize(scanner).height, greaterThan(200));
    expect(find.text('Ir a cobrar').hitTestable(), findsOneWidget);
    expect(find.text('Usar').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets(
    'Nueva venta conserva el escáner abierto y acumula lecturas hasta Ir a cobrar',
    (tester) async {
      final db = VendoDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      const session = AuthSession(
        accessToken: 'test-token',
        refreshToken: 'test-refresh',
        user: UserProfile(
          id: '33333333-3333-4333-8333-333333333333',
          username: 'cajero',
          fullName: 'Cajero Prueba',
        ),
        company: CompanyProfile(
          id: '11111111-1111-4111-8111-111111111111',
          name: 'Tienda La Palma',
          slug: 'tienda-la-palma',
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

      final catalogRepo = CatalogRepository(db: db, syncApi: CatalogSyncApi());
      await tester.runAsync(() async {
        await catalogRepo.createProductOffline(
          companyId: session.company.id,
          storeId: session.activeStore!.id,
          name: 'Maíz Blanco',
          sku: 'MZ-100',
          barcode: '7501055300001',
          unit: 'bulto',
          quantityScale: 1,
          salePriceCents: 15600,
          initialStockQty: 10,
        );
        await catalogRepo.createProductOffline(
          companyId: session.company.id,
          storeId: session.activeStore!.id,
          name: 'Arroz',
          sku: 'AR-100',
          barcode: '7501055300002',
          unit: 'pieza',
          quantityScale: 1,
          salePriceCents: 4000,
          initialStockQty: 10,
        );
      });

      final router = GoRouter(
        initialLocation: '/sales',
        routes: [
          GoRoute(
            path: '/sales',
            builder: (context, state) => const NewSaleScreen(),
          ),
          GoRoute(
            path: '/scanner',
            builder: (context, state) => BarcodeScannerScreen(
              continuousSales: state.uri.queryParameters['mode'] == 'sale',
              startCamera: false,
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            vendoDatabaseProvider.overrideWithValue(db),
            authControllerProvider.overrideWith(
              () => _TestAuthController(session),
            ),
            salesSearchResultsProvider.overrideWith(
              (ref) => Stream.value(const []),
            ),
          ],
          child: MaterialApp.router(
            theme: buildVendoLightTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Escanear'));
      await tester.pumpAndSettle();
      expect(find.text('Escanear para vender'), findsOneWidget);
      expect(find.text('Ir a cobrar'), findsOneWidget);

      await _enterManualCode(tester, '7501055300001');
      expect(find.text('Escanear para vender'), findsOneWidget);
      expect(find.text('Maíz Blanco'), findsOneWidget);
      expect(find.text('\$156.00 / bulto'), findsOneWidget);
      expect(find.textContaining('\$156.00'), findsWidgets);

      await _enterManualCode(tester, '7501055300002');
      expect(find.text('Escanear para vender'), findsOneWidget);
      expect(find.text('Arroz'), findsOneWidget);
      expect(find.text('Total  \$196.00'), findsOneWidget);

      await _enterManualCode(tester, '999999');
      expect(find.textContaining('Código desconocido: 999999'), findsOneWidget);
      expect(find.text('Registrar producto'), findsOneWidget);
      expect(find.text('Total  \$196.00'), findsOneWidget);

      await tester.tap(find.text('Ir a cobrar'));
      await tester.pumpAndSettle();
      expect(find.text('Nueva venta'), findsOneWidget);
      expect(find.text('Carrito vacío'), findsNothing);
      expect(find.textContaining('\$196.00'), findsWidgets);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );

  testWidgets(
    'Reintenta menor resolución y cámara frontal cuando unsupported falla',
    (tester) async {
      final previous = MobileScannerPlatform.instance;
      final camera = _TestCamera(
        onStart: (options) async {
          if (options.cameraDirection == CameraFacing.front &&
              options.cameraResolution == const Size(1280, 720)) {
            return const MobileScannerViewAttributes(
              cameraDirection: CameraFacing.front,
              currentTorchMode: TorchState.unavailable,
              size: Size(1280, 720),
            );
          }
          throw const MobileScannerException(
            errorCode: MobileScannerErrorCode.unsupported,
          );
        },
      );
      MobileScannerPlatform.instance = camera;
      addTearDown(() => MobileScannerPlatform.instance = previous);
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: buildVendoLightTheme(),
            home: const BarcodeScannerScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(camera.startCalls, hasLength(3));
      expect(camera.startCalls[0].cameraDirection, CameraFacing.back);
      expect(camera.startCalls[0].cameraResolution, const Size(1280, 720));
      expect(camera.startCalls[1].cameraDirection, CameraFacing.back);
      expect(camera.startCalls[1].cameraResolution, const Size(640, 480));
      expect(camera.startCalls[2].cameraDirection, CameraFacing.front);
      expect(camera.startCalls[2].cameraResolution, const Size(1280, 720));
      expect(find.byKey(_TestCamera.previewKey), findsOneWidget);
      expect(find.text('Cámara no disponible'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );

  testWidgets(
    'Muestra código de error tras agotar resoluciones y cámaras sin permiso denegado',
    (tester) async {
      final previous = MobileScannerPlatform.instance;
      final camera = _TestCamera(
        onStart: (options) async {
          throw const MobileScannerException(
            errorCode: MobileScannerErrorCode.unsupported,
          );
        },
      );
      MobileScannerPlatform.instance = camera;
      addTearDown(() => MobileScannerPlatform.instance = previous);
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: buildVendoLightTheme(),
            home: const BarcodeScannerScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(camera.startCalls, hasLength(4));
      expect(find.text('Cámara no disponible'), findsOneWidget);
      expect(find.text('Código: unsupported'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );

  testWidgets(
    'No reintenta cámaras cuando el permiso fue denegado',
    (tester) async {
      final previous = MobileScannerPlatform.instance;
      final camera = _TestCamera(
        onStart: (options) async {
          throw const MobileScannerException(
            errorCode: MobileScannerErrorCode.permissionDenied,
          );
        },
      );
      MobileScannerPlatform.instance = camera;
      addTearDown(() => MobileScannerPlatform.instance = previous);
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: buildVendoLightTheme(),
            home: const BarcodeScannerScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(camera.startCalls, hasLength(1));
      expect(find.text('Permiso de cámara denegado'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );

  testWidgets(
    'Desespeja la vista en cámara frontal y muestra guía de distancia en ventas',
    (tester) async {
      final previous = MobileScannerPlatform.instance;
      final camera = _TestCamera();
      MobileScannerPlatform.instance = camera;
      addTearDown(() => MobileScannerPlatform.instance = previous);
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: buildVendoLightTheme(),
            home: const BarcodeScannerScreen(continuousSales: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      Transform previewTransform() => tester.widget<Transform>(
            find
                .ancestor(
                  of: find.byType(MobileScanner),
                  matching: find.byType(Transform),
                )
                .first,
          );

      expect(previewTransform().transform.storage[0], 1.0);
      expect(
        find.text('Pasa cada producto frente a la cámara'),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Cambiar a cámara frontal'));
      await tester.pumpAndSettle();

      expect(previewTransform().transform.storage[0], -1.0);
      expect(
        find.text('Pasa el código a 25–40 cm frente a la cámara'),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );
}

Future<void> _enterManualCode(WidgetTester tester, String code) async {
  await tester.enterText(
    find.widgetWithText(TextField, 'Código manual o SKU'),
    code,
  );
  await tester.tap(find.widgetWithText(FilledButton, 'Usar'));
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 80)),
  );
  await tester.pump();
}
