import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vendo/app/theme/vendo_tokens.dart';
import 'package:vendo/features/auth/presentation/auth_controller.dart';
import 'package:vendo/shared/widgets/quiero_section_header.dart';

class PasswordRecoveryScreen extends ConsumerStatefulWidget {
  const PasswordRecoveryScreen({super.key, this.initialUsername});

  final String? initialUsername;

  @override
  ConsumerState<PasswordRecoveryScreen> createState() =>
      _PasswordRecoveryScreenState();
}

class _PasswordRecoveryScreenState
    extends ConsumerState<PasswordRecoveryScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _usernameCtrl =
      TextEditingController(text: widget.initialUsername?.trim() ?? '');
  final _codeCtrl = TextEditingController();
  final _newPasswordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();
  bool _showPassword = false;
  bool _submitted = false;

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _codeCtrl.dispose();
    _newPasswordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (ref.read(authControllerProvider).isLoading ||
        !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _submitted = true);
    await ref.read(authControllerProvider.notifier).resetPasswordWithCode(
          username: _usernameCtrl.text.trim(),
          resetCode: _codeCtrl.text.trim(),
          newPassword: _newPasswordCtrl.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: quieroSectionHeader(context, title: 'Recuperar acceso'),
      backgroundColor: quieroSectionBackground,
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(VendoSpacing.lg),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(VendoSpacing.lg),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Restablecer contraseña',
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: VendoSpacing.xs),
                      Text(
                        'Pide a un dueño o administrador de tu tienda un código temporal de recuperación desde su pantalla de Más → Recuperar acceso.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: VendoColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: VendoSpacing.lg),
                      TextFormField(
                        controller: _usernameCtrl,
                        enabled: !auth.isLoading,
                        autocorrect: false,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Usuario',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (v) => (v?.trim().length ?? 0) < 3
                            ? 'Ingresa tu usuario (mínimo 3 caracteres).'
                            : null,
                      ),
                      const SizedBox(height: VendoSpacing.md),
                      TextFormField(
                        controller: _codeCtrl,
                        enabled: !auth.isLoading,
                        autocorrect: false,
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Código temporal',
                          hintText: 'Ej. ABCD-1234',
                          prefixIcon: Icon(Icons.vpn_key_outlined),
                        ),
                        validator: (v) {
                          final cleaned =
                              (v ?? '').replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
                          if (cleaned.length < 4) {
                            return 'Ingresa el código de recuperación.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: VendoSpacing.md),
                      TextFormField(
                        controller: _newPasswordCtrl,
                        enabled: !auth.isLoading,
                        obscureText: !_showPassword,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: 'Nueva contraseña',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _showPassword
                                ? 'Ocultar contraseña'
                                : 'Mostrar contraseña',
                            onPressed: () =>
                                setState(() => _showPassword = !_showPassword),
                            icon: Icon(_showPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined),
                          ),
                        ),
                        validator: (v) {
                          if ((v?.length ?? 0) < 8) {
                            return 'Usa al menos 8 caracteres.';
                          }
                          if (v!.trim().isEmpty) {
                            return 'La contraseña no puede ser solo espacios.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: VendoSpacing.md),
                      TextFormField(
                        controller: _confirmPasswordCtrl,
                        enabled: !auth.isLoading,
                        obscureText: !_showPassword,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        decoration: const InputDecoration(
                          labelText: 'Confirmar nueva contraseña',
                          prefixIcon: Icon(Icons.lock_reset_outlined),
                        ),
                        validator: (v) => v != _newPasswordCtrl.text
                            ? 'Las contraseñas no coinciden.'
                            : null,
                      ),
                      if (_submitted && auth.errorMessage != null) ...[
                        const SizedBox(height: VendoSpacing.md),
                        Text(
                          auth.errorMessage!,
                          style: const TextStyle(color: VendoColors.error),
                        ),
                      ],
                      const SizedBox(height: VendoSpacing.lg),
                      FilledButton(
                        onPressed: auth.isLoading ? null : _submit,
                        child: auth.isLoading
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Restablecer e ingresar'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
