import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vendo/app/theme/vendo_tokens.dart';
import 'package:vendo/features/auth/presentation/auth_controller.dart';
import 'package:vendo/shared/widgets/quiero_section_header.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _showPasswords = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    final error =
        await ref.read(authControllerProvider.notifier).changePassword(
              currentPassword: _currentCtrl.text,
              newPassword: _newCtrl.text,
            );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
            'Contraseña actualizada. Tus otros dispositivos cerraron sesión.'),
      ),
    );
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: quieroSectionHeader(context, title: 'Cambiar contraseña'),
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
                        'Actualiza tu contraseña',
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: VendoSpacing.xs),
                      Text(
                        'Al guardarla se mantendrá activa esta sesión y se cerrarán las sesiones anteriores en otros teléfonos.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: VendoColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: VendoSpacing.lg),
                      TextFormField(
                        controller: _currentCtrl,
                        enabled: !_saving,
                        obscureText: !_showPasswords,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: 'Contraseña actual',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _showPasswords
                                ? 'Ocultar contraseñas'
                                : 'Mostrar contraseñas',
                            onPressed: () => setState(
                                () => _showPasswords = !_showPasswords),
                            icon: Icon(_showPasswords
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined),
                          ),
                        ),
                        validator: (v) => (v?.isEmpty ?? true)
                            ? 'Ingresa tu contraseña actual.'
                            : null,
                      ),
                      const SizedBox(height: VendoSpacing.md),
                      TextFormField(
                        controller: _newCtrl,
                        enabled: !_saving,
                        obscureText: !_showPasswords,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Nueva contraseña',
                          prefixIcon: Icon(Icons.password_outlined),
                        ),
                        validator: (v) {
                          if ((v?.length ?? 0) < 8) {
                            return 'Usa al menos 8 caracteres.';
                          }
                          if (v!.trim().isEmpty) {
                            return 'La contraseña no puede ser solo espacios.';
                          }
                          if (v == _currentCtrl.text) {
                            return 'Elige una contraseña distinta a la actual.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: VendoSpacing.md),
                      TextFormField(
                        controller: _confirmCtrl,
                        enabled: !_saving,
                        obscureText: !_showPasswords,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _save(),
                        decoration: const InputDecoration(
                          labelText: 'Confirmar nueva contraseña',
                          prefixIcon: Icon(Icons.lock_reset_outlined),
                        ),
                        validator: (v) => v != _newCtrl.text
                            ? 'Las contraseñas no coinciden.'
                            : null,
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: VendoSpacing.md),
                        Text(
                          _error!,
                          style: const TextStyle(color: VendoColors.error),
                        ),
                      ],
                      const SizedBox(height: VendoSpacing.lg),
                      FilledButton(
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Guardar contraseña'),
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
