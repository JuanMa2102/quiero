import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vendo/app/theme/vendo_tokens.dart';
import 'package:vendo/features/auth/presentation/auth_controller.dart';
import 'package:vendo/shared/widgets/quiero_logo.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _showPassword = false;

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (ref.read(authControllerProvider).isLoading ||
        !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    FocusScope.of(context).unfocus();
    await ref.read(authControllerProvider.notifier).login(
          username: _usernameCtrl.text.trim(),
          password: _passwordCtrl.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final theme = Theme.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: VendoColors.background,
        body: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Stack(
            children: [
              const Positioned.fill(
                  child: CustomPaint(painter: _LoginBackdrop())),
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _LoginHero(),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(26),
                              boxShadow: const [
                                BoxShadow(
                                    color: Color(0x191E40AF),
                                    blurRadius: 28,
                                    offset: Offset(0, 12)),
                              ],
                            ),
                            child: Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(22, 22, 22, 20),
                              child: AutofillGroup(
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Text('Iniciar sesión',
                                          style: theme.textTheme.headlineSmall
                                              ?.copyWith(
                                                  fontWeight: FontWeight.w800)),
                                      const SizedBox(height: 4),
                                      const Text(
                                          'Accede a tu cuenta de Quiero'),
                                      const SizedBox(height: 22),
                                      TextFormField(
                                        controller: _usernameCtrl,
                                        enabled: !auth.isLoading,
                                        autofillHints: const [
                                          AutofillHints.username
                                        ],
                                        textInputAction: TextInputAction.next,
                                        autocorrect: false,
                                        decoration: const InputDecoration(
                                          labelText: 'Usuario',
                                          prefixIcon:
                                              _FieldIcon(Icons.person_outline),
                                        ),
                                        validator: (value) => (value
                                                        ?.trim()
                                                        .length ??
                                                    0) <
                                                3
                                            ? 'Ingresa tu usuario (mínimo 3 caracteres).'
                                            : null,
                                      ),
                                      const SizedBox(height: 12),
                                      TextFormField(
                                        controller: _passwordCtrl,
                                        enabled: !auth.isLoading,
                                        autofillHints: const [
                                          AutofillHints.password
                                        ],
                                        obscureText: !_showPassword,
                                        textInputAction: TextInputAction.done,
                                        onFieldSubmitted: (_) => _submit(),
                                        decoration: InputDecoration(
                                          labelText: 'Contraseña',
                                          prefixIcon: const _FieldIcon(
                                              Icons.lock_outline),
                                          suffixIcon: IconButton(
                                            tooltip: _showPassword
                                                ? 'Ocultar contraseña'
                                                : 'Mostrar contraseña',
                                            onPressed: () => setState(() =>
                                                _showPassword = !_showPassword),
                                            icon: Icon(_showPassword
                                                ? Icons.visibility_off_outlined
                                                : Icons.visibility_outlined),
                                          ),
                                        ),
                                        validator: (value) =>
                                            (value?.isEmpty ?? true)
                                                ? 'Ingresa tu contraseña.'
                                                : null,
                                      ),
                                      if (auth.errorMessage != null) ...[
                                        const SizedBox(height: 12),
                                        Semantics(
                                            liveRegion: true,
                                            child: Text(auth.errorMessage!,
                                                style: const TextStyle(
                                                    color: VendoColors.error))),
                                      ],
                                      const SizedBox(height: 20),
                                      FilledButton(
                                        onPressed:
                                            auth.isLoading ? null : _submit,
                                        child: auth.isLoading
                                            ? const SizedBox.square(
                                                dimension: 20,
                                                child:
                                                    CircularProgressIndicator(
                                                        strokeWidth: 2))
                                            : const Wrap(
                                                alignment: WrapAlignment.center,
                                                crossAxisAlignment:
                                                    WrapCrossAlignment.center,
                                                spacing: 8,
                                                children: [
                                                  Text('Iniciar sesión'),
                                                  Icon(Icons.arrow_forward,
                                                      size: 19)
                                                ],
                                              ),
                                      ),
                                      const SizedBox(height: 8),
                                      TextButton(
                                        onPressed: auth.isLoading
                                            ? null
                                            : () {
                                                final u =
                                                    _usernameCtrl.text.trim();
                                                final query = u.isEmpty
                                                    ? ''
                                                    : '?username=${Uri.encodeQueryComponent(u)}';
                                                context.push(
                                                    '/recover-password$query');
                                              },
                                        child: const Text(
                                            '¿Olvidaste tu contraseña?',
                                            textAlign: TextAlign.center),
                                      ),
                                      TextButton(
                                        onPressed: auth.isLoading
                                            ? null
                                            : () => context.push('/register'),
                                        child: const Text(
                                            'Crear cuenta o usar invitación',
                                            textAlign: TextAlign.center),
                                      ),
                                      const SizedBox(height: 14),
                                      const _LoginFeatures(),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoginHero extends StatelessWidget {
  const _LoginHero();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12, top: 8),
        child: Row(
          children: [
            Expanded(
              flex: 6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const ColorFiltered(
                    colorFilter: ColorFilter.matrix(<double>[
                      0,
                      0,
                      0,
                      0,
                      255,
                      0,
                      0,
                      0,
                      0,
                      255,
                      0,
                      0,
                      0,
                      0,
                      255,
                      -1,
                      0,
                      0,
                      0,
                      255,
                    ]),
                    child: QuieroLogo(width: 180),
                  ),
                  const SizedBox(height: 10),
                  const Text('Tu tiendita, más simple y rápida.',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                          color: const Color(0xFF38A3FF),
                          borderRadius: BorderRadius.circular(4))),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Expanded(
              flex: 5,
              child: AspectRatio(
                  aspectRatio: 1, child: CustomPaint(painter: _Storefront())),
            ),
          ],
        ),
      );
}

class _FieldIcon extends StatelessWidget {
  const _FieldIcon(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(8),
        child: DecoratedBox(
          decoration: BoxDecoration(
              color: VendoColors.surfaceMuted,
              borderRadius: BorderRadius.circular(10)),
          child: SizedBox.square(
              dimension: 34,
              child: Icon(icon, color: VendoColors.primary, size: 20)),
        ),
      );
}

class _LoginFeatures extends StatelessWidget {
  const _LoginFeatures();

  @override
  Widget build(BuildContext context) => const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
              child: _Feature(Icons.qr_code_scanner, 'Escanea', 'Productos')),
          Expanded(
              child:
                  _Feature(Icons.layers_outlined, 'Controla', 'Tu inventario')),
          Expanded(
              child: _Feature(Icons.bar_chart_rounded, 'Vende', 'Más rápido')),
        ],
      );
}

class _Feature extends StatelessWidget {
  const _Feature(this.icon, this.title, this.caption);
  final IconData icon;
  final String title;
  final String caption;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          _FieldIcon(icon),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w800)),
          Text(caption,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall),
        ],
      );
}

class _LoginBackdrop extends CustomPainter {
  const _LoginBackdrop();

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final wave = Path()
      ..lineTo(width, 0)
      ..lineTo(width, 178)
      ..cubicTo(width * .72, 256, width * .25, 190, 0, 287)
      ..close();
    canvas.drawPath(wave, Paint()..color = const Color(0xFF2563EB));
    final navy = Path()
      ..lineTo(width, 0)
      ..lineTo(width, 148)
      ..cubicTo(width * .74, 226, width * .24, 166, 0, 247)
      ..close();
    canvas.drawPath(
        navy,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFF0F172A), Color(0xFF183457)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(Rect.fromLTWH(0, 0, width, 250)));
  }

  @override
  bool shouldRepaint(_LoginBackdrop oldDelegate) => false;
}

class _Storefront extends CustomPainter {
  const _Storefront();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 140, size.height / 140);

    void box(
        double x, double y, double w, double h, double radius, Color color) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x, y, w, h), Radius.circular(radius)),
          Paint()..color = color);
    }

    canvas.drawOval(const Rect.fromLTWH(7, 119, 127, 13),
        Paint()..color = const Color(0x55000000));
    box(32, 41, 91, 83, 8, const Color(0xFF93B9E7));
    box(24, 43, 87, 81, 7, const Color(0xFFE9F2FF));
    box(34, 73, 34, 28, 4, const Color(0xFFFBBF68));
    box(49, 73, 3, 28, 0, const Color(0xFFFDE8B7));
    box(34, 86, 34, 3, 0, const Color(0xFFFDE8B7));
    box(76, 73, 25, 51, 4, const Color(0xFF18498C));
    box(81, 78, 15, 26, 3, const Color(0xFF89CBFF));
    box(84, 109, 4, 2, 1, Colors.white);
    for (var i = 0; i < 6; i++) {
      final x = 14.0 + i * 18;
      final upper = 27.0 + i * 15;
      final segment = Path()
        ..moveTo(upper, 31)
        ..lineTo(upper + 15, 31)
        ..lineTo(x + 18, 55)
        ..quadraticBezierTo(x + 18, 67, x + 9, 67)
        ..quadraticBezierTo(x, 67, x, 55)
        ..close();
      canvas.drawPath(
          segment,
          Paint()
            ..color =
                i.isEven ? const Color(0xFF2581FA) : const Color(0xFFF1F5FF));
    }
    box(25, 25, 95, 8, 4, const Color(0xFF3488FF));
    box(12, 110, 26, 14, 3, const Color(0xFFEFAF3D));
    box(12, 110, 26, 4, 2, const Color(0xFFFFD374));
    for (final (x, y) in [(17.0, 107.0), (25.0, 104.0), (33.0, 107.0)]) {
      canvas.drawCircle(
          Offset(x, y), 5, Paint()..color = const Color(0xFFF66950));
    }
    canvas.save();
    canvas.translate(115, 108);
    canvas.rotate(-.28);
    box(-4, -3, 9, 25, 3, const Color(0xFF0F172A));
    box(-17, -13, 31, 17, 6, const Color(0xFF243D60));
    box(-14, -9, 25, 8, 3, const Color(0xFF0F172A));
    box(-11, -6, 19, 2, 1, const Color(0xFF38BDF8));
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Storefront oldDelegate) => false;
}
