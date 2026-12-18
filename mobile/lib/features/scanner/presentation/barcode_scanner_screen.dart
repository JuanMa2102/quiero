import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:vendo/app/theme/vendo_tokens.dart';
import 'package:vendo/features/auth/presentation/auth_controller.dart';
import 'package:vendo/features/products/domain/catalog_models.dart';
import 'package:vendo/features/products/presentation/catalog_controller.dart';
import 'package:vendo/features/scanner/domain/scan_guard.dart';
import 'package:vendo/features/sales/presentation/sales_controller.dart';

/// Scanner reutilizable. El flujo de ventas mantiene la cámara abierta hasta
/// que el cajero pulsa "Ir a cobrar"; otros flujos devuelven una sola lectura.
class BarcodeScannerScreen extends ConsumerStatefulWidget {
  const BarcodeScannerScreen({
    super.key,
    this.title = 'Escanear código',
    this.hintText = 'Apunta al código de barras o escríbelo abajo',
    this.continuousSales = false,
    this.startCamera = true,
  });

  final String title;
  final String hintText;
  final bool continuousSales;

  /// Permite probar el flujo con entrada manual sin inicializar hardware.
  final bool startCamera;

  @override
  ConsumerState<BarcodeScannerScreen> createState() =>
      _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends ConsumerState<BarcodeScannerScreen>
    with WidgetsBindingObserver {
  static const _feedbackChannel = MethodChannel('com.eben.vendo/scan_feedback');
  static const _preferredCameraResolutions = <Size>[
    Size(1280, 720),
    Size(640, 480),
  ];

  late MobileScannerController _controller;
  late final ScanCooldownGuard _guard = ScanCooldownGuard(
    cooldown: widget.continuousSales
        ? const Duration(seconds: 2)
        : const Duration(milliseconds: 1800),
    requireIntentionalResetForSameCode: false,
  );
  final _manualCtrl = TextEditingController();
  final _manualFocus = FocusNode();

  bool _hasPopped = false;
  bool _torchEnabled = false;
  bool _isRegistering = false;
  bool _isCameraStarting = false;
  CameraFacing _facing = CameraFacing.back;
  ProductEntity? _lastAddedProduct;
  String? _statusMessage;
  String? _unknownCode;
  String? _cameraStartError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = _buildController(
      cameraResolution: _preferredCameraResolutions.first,
    );
    if (widget.startCamera) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _startCamera();
      });
    }
  }

  MobileScannerController _buildController({required Size cameraResolution}) {
    return MobileScannerController(
      autoStart: false,
      cameraResolution: cameraResolution,
      detectionSpeed: widget.continuousSales
          ? DetectionSpeed.normal
          : DetectionSpeed.noDuplicates,
      detectionTimeoutMs: widget.continuousSales ? 80 : 120,
      facing: _facing,
      torchEnabled: false,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_disposeScanner());
    _manualCtrl.dispose();
    _manualFocus.dispose();
    super.dispose();
  }

  bool get _isAppBackgrounded {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached;
  }

  Future<void> _replaceControllerResolution(Size resolution) async {
    if (!mounted || _controller.cameraResolution == resolution) return;
    final previous = _controller;
    final next = _buildController(cameraResolution: resolution);
    setState(() {
      _controller = next;
    });
    await WidgetsBinding.instance.endOfFrame;
    await previous.dispose();
  }

  Future<void> _stopControllerSafely(MobileScannerController controller) async {
    try {
      await controller.stop();
    } catch (_) {
      // Ignora errores si la cámara no había terminado de inicializar.
    }
  }

  Future<void> _startCamera({CameraFacing? direction}) async {
    if (!mounted ||
        !widget.startCamera ||
        _isRegistering ||
        _isCameraStarting ||
        (_controller.value.isRunning && direction == null)) {
      return;
    }

    setState(() {
      _isCameraStarting = true;
      _cameraStartError = null;
    });
    try {
      if (_controller.value.isRunning) {
        await _stopControllerSafely(_controller);
      }
      if (!mounted) return;

      final initialFacing = direction ?? _facing;
      final facings = direction != null
          ? <CameraFacing>[direction]
          : <CameraFacing>[initialFacing, _oppositeCamera(initialFacing)];
      final attempts = <({CameraFacing facing, Size resolution})>[
        for (final facing in facings)
          for (final resolution in _preferredCameraResolutions)
            (facing: facing, resolution: resolution),
      ];

      var activeFacing = initialFacing;
      for (final attempt in attempts) {
        if (!mounted || _isAppBackgrounded) break;
        if (_controller.cameraResolution != attempt.resolution) {
          await _replaceControllerResolution(attempt.resolution);
          if (!mounted || _isAppBackgrounded) break;
        }
        if (_controller.value.isRunning ||
            _controller.value.error?.errorCode ==
                MobileScannerErrorCode.controllerAlreadyInitialized) {
          await _stopControllerSafely(_controller);
          if (!mounted || _isAppBackgrounded) break;
        }

        await _controller.start(cameraDirection: attempt.facing);
        if (!mounted) return;

        if (_controller.value.isRunning) {
          activeFacing = attempt.facing;
          break;
        }

        final error = _controller.value.error;
        debugPrint(
          'Quiero: no se pudo iniciar la cámara ${attempt.facing.name} '
          '(${attempt.resolution.width.toInt()}x${attempt.resolution.height.toInt()}): $error',
        );
        if (error?.errorCode == MobileScannerErrorCode.permissionDenied ||
            error?.errorCode == MobileScannerErrorCode.controllerDisposed) {
          break;
        }
      }

      if (mounted) {
        setState(() {
          _facing = activeFacing;
          _torchEnabled = _controller.value.torchState == TorchState.on;
          _cameraStartError = null;
        });
      }
    } catch (error) {
      debugPrint('Quiero: error del controlador de cámara: $error');
      if (mounted) {
        setState(() {
          _cameraStartError =
              'No se pudo abrir la cámara. Revisa el permiso o usa la entrada manual.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isCameraStarting = false);
      } else {
        _isCameraStarting = false;
      }
    }
  }

  Future<void> _stopCamera() async {
    if (!widget.startCamera || !_controller.value.isRunning) return;
    try {
      await _controller.stop();
    } catch (_) {
      // La entrada manual sigue disponible si la cámara no puede detenerse.
    }
  }

  Future<void> _disposeScanner() async {
    try {
      await _controller.stop();
    } catch (_) {
      // Puede que la cámara nunca se haya iniciado.
    }
    await _controller.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.startCamera) return;
    if (state == AppLifecycleState.resumed) {
      unawaited(_startCamera());
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      unawaited(_stopCamera());
    }
  }

  Future<void> _acceptCode(String? raw) async {
    if (_hasPopped || _isRegistering || !mounted) return;
    final accepted = _guard.tryAccept(raw);
    if (accepted == null) return;

    if (widget.continuousSales) {
      _manualCtrl.clear();
      await _processSalesCode(accepted);
      return;
    }

    _hasPopped = true;
    await _playSuccessFeedback();
    if (!mounted) return;
    Navigator.of(context).pop<String>(accepted);
  }

  Future<void> _processSalesCode(String code) async {
    final session = ref.read(authControllerProvider).session;
    final store = session?.activeStore;
    if (session == null || store == null) {
      await _showScanError('Selecciona una tienda activa para vender.');
      return;
    }

    try {
      final repository = ref.read(catalogRepositoryProvider);
      final product = await repository.findByBarcodeOrSku(
        companyId: session.company.id,
        storeId: store.id,
        code: code,
        includeInactive: false,
      );
      if (!mounted) return;

      if (product != null) {
        final added =
            ref.read(salesCartControllerProvider.notifier).addProduct(product);
        if (added) {
          setState(() {
            _lastAddedProduct = product;
            _statusMessage = null;
            _unknownCode = null;
          });
          await _playSuccessFeedback();
        } else {
          final message = ref.read(salesCartControllerProvider).errorMessage ??
              'No se pudo agregar ${product.name} al carrito.';
          await _showScanError(message);
        }
        return;
      }

      final inactive = await repository.findByBarcodeOrSku(
        companyId: session.company.id,
        storeId: store.id,
        code: code,
        includeInactive: true,
      );
      if (!mounted) return;

      if (inactive != null && !inactive.isActive) {
        await _showScanError(
            'El producto "${inactive.name}" está desactivado.');
      } else {
        await _showScanError(
          'Código desconocido: $code. Registra el producto para agregarlo.',
          unknownCode: code,
        );
      }
    } catch (_) {
      if (!mounted) return;
      await _showScanError(
        'No se pudo consultar el catálogo. Intenta escanearlo de nuevo.',
      );
    }
  }

  Future<void> _showScanError(String message, {String? unknownCode}) async {
    if (!mounted) return;
    setState(() {
      _statusMessage = message;
      _unknownCode = unknownCode;
    });
    await _playErrorFeedback();
  }

  Future<void> _playSuccessFeedback() async {
    try {
      await _feedbackChannel.invokeMethod<void>('success');
    } on PlatformException {
      // El tono nativo solo está disponible en Android.
    } on MissingPluginException {
      // El tono nativo solo está disponible en Android.
    }
    try {
      await HapticFeedback.lightImpact();
    } on PlatformException {
      // Continúa el escaneo aunque el dispositivo no tenga vibración.
    } on MissingPluginException {
      // Continúa el escaneo aunque el dispositivo no tenga vibración.
    }
  }

  Future<void> _playErrorFeedback() async {
    try {
      await _feedbackChannel.invokeMethod<void>('error');
    } on PlatformException {
      // El tono nativo solo está disponible en Android.
    } on MissingPluginException {
      // El tono nativo solo está disponible en Android.
    }
    try {
      await HapticFeedback.heavyImpact();
    } on PlatformException {
      // Continúa el escaneo aunque el dispositivo no tenga vibración.
    } on MissingPluginException {
      // Continúa el escaneo aunque el dispositivo no tenga vibración.
    }
  }

  Future<void> _registerUnknownProduct() async {
    final code = _unknownCode;
    if (code == null || _isRegistering) return;

    setState(() => _isRegistering = true);
    await _stopCamera();

    try {
      if (!mounted) return;
      await context.push<void>(
        Uri(path: '/sales/new-product', queryParameters: {'barcode': code})
            .toString(),
      );
      _guard.resetSameCodeLock(code);
      if (mounted) {
        setState(() {
          _statusMessage = null;
          _unknownCode = null;
        });
      }
    } catch (error, stack) {
      FlutterError.reportError(FlutterErrorDetails(
        exception: error,
        stack: stack,
        context: ErrorDescription('al abrir el registro desde el escáner'),
      ));
      if (mounted) {
        setState(() =>
            _statusMessage = 'No se pudo abrir el registro. Intenta de nuevo.');
      }
    } finally {
      if (mounted) {
        setState(() => _isRegistering = false);
        unawaited(_startCamera());
      }
    }
  }

  Future<void> _toggleTorch() async {
    if (_facing == CameraFacing.front) return;
    try {
      await _controller.toggleTorch();
      if (mounted) setState(() => _torchEnabled = !_torchEnabled);
    } catch (_) {
      // Ignora si el dispositivo no tiene flash disponible.
    }
  }

  CameraFacing _oppositeCamera(CameraFacing facing) =>
      facing == CameraFacing.back ? CameraFacing.front : CameraFacing.back;

  Future<void> _switchCamera() =>
      _startCamera(direction: _oppositeCamera(_facing));

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(salesCartControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.continuousSales ? 'Escanear para vender' : widget.title,
        ),
        actions: [
          IconButton(
            tooltip: _facing == CameraFacing.back
                ? 'Cambiar a cámara frontal'
                : 'Cambiar a cámara trasera',
            icon: const Icon(Icons.cameraswitch_outlined),
            onPressed: _switchCamera,
          ),
          IconButton(
            tooltip: _facing == CameraFacing.front
                ? 'Linterna no disponible en cámara frontal'
                : (_torchEnabled ? 'Apagar linterna' : 'Encender linterna'),
            icon: Icon(_torchEnabled ? Icons.flash_on : Icons.flash_off),
            onPressed: _facing == CameraFacing.front ? null : _toggleTorch,
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Transform.flip(
            flipX: _facing == CameraFacing.front,
            child: MobileScanner(
              key: ObjectKey(_controller),
              controller: _controller,
              placeholderBuilder: (context) =>
                  const ColoredBox(color: Colors.black),
              errorBuilder: (context, error) =>
                  const ColoredBox(color: Colors.black),
              onDetect: (capture) {
                if (capture.barcodes.isEmpty) return;
                final raw = capture.barcodes
                    .map((barcode) => barcode.rawValue)
                    .firstWhere(
                      (value) => value != null && value.trim().isNotEmpty,
                      orElse: () => null,
                    );
                _acceptCode(raw);
              },
            ),
          ),
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _controller,
            builder: (context, state, _) {
              final startError = _cameraStartError;
              if (startError != null && !_isCameraStarting) {
                return _CameraStartErrorFallback(
                  message: startError,
                  onUseManual: () => _manualFocus.requestFocus(),
                  onRetry: _startCamera,
                );
              }
              if (_isCameraStarting || !state.isInitialized) {
                if (!widget.startCamera) {
                  return const ColoredBox(color: Colors.black);
                }
                return const ColoredBox(
                  color: Colors.black,
                  child: Center(
                    child: CircularProgressIndicator(
                      color: VendoColors.brandBlue,
                    ),
                  ),
                );
              }
              final error = state.error;
              if (error != null) {
                return _ScannerErrorFallback(
                  error: error,
                  onUseManual: () => _manualFocus.requestFocus(),
                  onRetry: _startCamera,
                );
              }
              return _ScannerOverlay(
                message: widget.continuousSales
                    ? (_facing == CameraFacing.front
                        ? 'Pasa el código a 25–40 cm frente a la cámara'
                        : 'Pasa cada producto frente a la cámara')
                    : (_facing == CameraFacing.front
                        ? '${widget.hintText} (a 25–40 cm)'
                        : widget.hintText),
              );
            },
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          color: VendoColors.surface,
          padding: const EdgeInsets.fromLTRB(
            VendoSpacing.lg,
            VendoSpacing.sm,
            VendoSpacing.lg,
            VendoSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.continuousSales) ...[
                _ContinuousSalesBar(
                  cart: cart,
                  lastAddedProduct: _lastAddedProduct,
                  statusMessage: _statusMessage,
                  canRegisterUnknown: _unknownCode != null,
                  isRegistering: _isRegistering,
                  onRegisterUnknown: _registerUnknownProduct,
                  onGoToCheckout: () => Navigator.of(context).pop<void>(),
                ),
                const SizedBox(height: VendoSpacing.sm),
              ],
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _manualCtrl,
                      focusNode: _manualFocus,
                      textInputAction: TextInputAction.done,
                      onSubmitted: _acceptCode,
                      decoration: InputDecoration(
                        labelText: 'Código manual o SKU',
                        hintText: 'ej. 7501055300001 o MZ-100',
                        isDense: widget.continuousSales,
                      ),
                    ),
                  ),
                  const SizedBox(width: VendoSpacing.sm),
                  SizedBox(
                    height: VendoSpacing.minTouchTarget,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize:
                            const Size(88, VendoSpacing.minTouchTarget),
                      ),
                      onPressed: () => _acceptCode(_manualCtrl.text),
                      child: const Text('Usar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScannerOverlay extends StatelessWidget {
  const _ScannerOverlay({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: Center(
            child: Container(
              width: 260,
              height: 150,
              decoration: BoxDecoration(
                border: Border.all(
                  color: VendoColors.brandBlue,
                  width: 2.5,
                ),
                borderRadius: BorderRadius.circular(VendoSpacing.radius),
              ),
            ),
          ),
        ),
        Positioned(
          left: VendoSpacing.lg,
          right: VendoSpacing.lg,
          bottom: VendoSpacing.lg,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: VendoSpacing.md,
                vertical: VendoSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: VendoColors.brandNavy.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(VendoSpacing.radius),
              ),
              child: Text(
                message,
                style: const TextStyle(color: VendoColors.brandWhite),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ContinuousSalesBar extends StatelessWidget {
  const _ContinuousSalesBar({
    required this.cart,
    required this.lastAddedProduct,
    required this.statusMessage,
    required this.canRegisterUnknown,
    required this.isRegistering,
    required this.onRegisterUnknown,
    required this.onGoToCheckout,
  });

  final CartState cart;
  final ProductEntity? lastAddedProduct;
  final String? statusMessage;
  final bool canRegisterUnknown;
  final bool isRegistering;
  final VoidCallback onRegisterUnknown;
  final VoidCallback onGoToCheckout;

  @override
  Widget build(BuildContext context) {
    final latestItem = cart.items.isEmpty ? null : cart.items.last;
    final latestName = lastAddedProduct?.name ?? latestItem?.productName;
    final latestUnit = lastAddedProduct?.unit ?? latestItem?.unit;
    final latestPrice =
        lastAddedProduct?.salePriceCents ?? latestItem?.unitPriceCents;
    final hasError = statusMessage != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasError)
          Container(
            margin: const EdgeInsets.only(bottom: VendoSpacing.sm),
            padding: const EdgeInsets.symmetric(
              horizontal: VendoSpacing.md,
              vertical: VendoSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: VendoColors.error.withValues(alpha: 0.08),
              border: Border.all(color: VendoColors.error),
              borderRadius: BorderRadius.circular(VendoSpacing.radius),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline,
                  color: VendoColors.error,
                  size: 20,
                ),
                const SizedBox(width: VendoSpacing.sm),
                Expanded(
                  child: Text(
                    statusMessage!,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: VendoColors.error),
                  ),
                ),
                if (canRegisterUnknown)
                  TextButton(
                    onPressed: isRegistering ? null : onRegisterUnknown,
                    child: isRegistering
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Registrar producto'),
                  ),
              ],
            ),
          ),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    latestName ?? 'Escanea un producto para iniciar',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  if (latestName != null &&
                      latestUnit != null &&
                      latestPrice != null)
                    Text(
                      '${formatCentsMxn(latestPrice)} / $latestUnit',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  const SizedBox(height: VendoSpacing.xs),
                  Text(
                    'Total  ${formatCentsMxn(cart.totalCents)}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: VendoSpacing.sm),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, VendoSpacing.minTouchTarget),
              ),
              onPressed: onGoToCheckout,
              icon: const Icon(Icons.point_of_sale),
              label: const Text('Ir a cobrar'),
            ),
          ],
        ),
      ],
    );
  }
}

class _ScannerErrorFallback extends StatelessWidget {
  const _ScannerErrorFallback({
    required this.error,
    required this.onUseManual,
    required this.onRetry,
  });

  final MobileScannerException error;
  final VoidCallback onUseManual;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final isPermission =
        error.errorCode == MobileScannerErrorCode.permissionDenied;
    final title =
        isPermission ? 'Permiso de cámara denegado' : 'Cámara no disponible';
    final description = isPermission
        ? 'Habilita el permiso de cámara en los ajustes del teléfono para escanear códigos, o captura el código manualmente abajo.'
        : 'No se pudo iniciar la cámara en este dispositivo. Puedes escribir el código de barras o código interno abajo.';

    return Container(
      color: VendoColors.surfaceMuted,
      padding: const EdgeInsets.all(VendoSpacing.xl),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isPermission
                    ? Icons.no_photography_outlined
                    : Icons.videocam_off_outlined,
                size: 48,
                color: VendoColors.textSecondary,
              ),
              const SizedBox(height: VendoSpacing.md),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: VendoSpacing.sm),
              Text(
                description,
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
              if (!isPermission) ...[
                Text(
                  'Código: ${error.errorCode.name}',
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                if ((error.errorDetails?.message ?? '').trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: VendoSpacing.xs),
                    child: Text(
                      error.errorDetails!.message!,
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
              const SizedBox(height: VendoSpacing.lg),
              TextButton(
                  onPressed: onRetry, child: const Text('Reintentar cámara')),
              OutlinedButton.icon(
                onPressed: onUseManual,
                icon: const Icon(Icons.keyboard_outlined),
                label: const Text('Ingresar código manualmente'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CameraStartErrorFallback extends StatelessWidget {
  const _CameraStartErrorFallback({
    required this.message,
    required this.onUseManual,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onUseManual;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: VendoColors.surfaceMuted,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.videocam_off_outlined,
              size: 48,
              color: VendoColors.textSecondary,
            ),
            const SizedBox(height: VendoSpacing.md),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: VendoSpacing.xl),
              child: Text(message, textAlign: TextAlign.center),
            ),
            const SizedBox(height: VendoSpacing.md),
            TextButton(
                onPressed: onRetry, child: const Text('Reintentar cámara')),
            OutlinedButton.icon(
              onPressed: onUseManual,
              icon: const Icon(Icons.keyboard_outlined),
              label: const Text('Ingresar código manualmente'),
            ),
          ],
        ),
      ),
    );
  }
}
