import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vendo/app/theme/vendo_tokens.dart';
import 'package:vendo/features/auth/presentation/auth_controller.dart';
import 'package:vendo/shared/widgets/quiero_logo.dart';

enum RegisterMode { createCompany, joinInvite }

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key, this.initialInviteToken});

  final String? initialInviteToken;

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  var _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _company = TextEditingController();
  final _store = TextEditingController();
  final _invite = TextEditingController();
  RegisterMode _mode = RegisterMode.createCompany;
  int _step = -1;
  bool _showPassword = false;
  bool _submitted = false;

  bool get _joining => _mode == RegisterMode.joinInvite;
  int get _lastStep => _joining ? 1 : 2;

  @override
  void initState() {
    super.initState();
    final token = widget.initialInviteToken?.trim();
    if (token != null && token.isNotEmpty) {
      _mode = RegisterMode.joinInvite;
      _invite.text = token;
      _step = 0;
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _username,
      _password,
      _company,
      _store,
      _invite
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _back() {
    if (ref.read(authControllerProvider).isLoading) return;
    if (_step < 0) {
      Navigator.of(context).maybePop();
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _step--;
      _formKey = GlobalKey<FormState>();
      _submitted = false;
    });
  }

  Future<void> _next() async {
    if (ref.read(authControllerProvider).isLoading) return;
    if (_step >= 0 && !(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    if (_step < _lastStep) {
      setState(() {
        _step++;
        _formKey = GlobalKey<FormState>();
      });
      return;
    }

    setState(() => _submitted = true);
    final notifier = ref.read(authControllerProvider.notifier);
    if (_joining) {
      await notifier.registerWithInvite(
        inviteInput: _invite.text.trim(),
        username: _username.text.trim(),
        password: _password.text,
        fullName: _name.text.trim(),
      );
    } else {
      await notifier.registerCompany(
        username: _username.text.trim(),
        password: _password.text,
        fullName: _name.text.trim(),
        companyName: _company.text.trim(),
        initialStoreName: _store.text.trim(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final labels = _joining
        ? const ['Invitación', 'Tu cuenta']
        : const ['Tu cuenta', 'Empresa', 'Tienda'];

    return PopScope(
      canPop: !auth.isLoading && _step < 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _step >= 0) _back();
      },
      child: Scaffold(
        backgroundColor: VendoColors.surface,
        appBar: AppBar(
          leading: BackButton(onPressed: auth.isLoading ? () {} : _back),
          title: const Text('Crear cuenta'),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      key: ValueKey((_mode, _step)),
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_step >= 0) ...[
                              _ProgressSteps(labels: labels, current: _step),
                              const SizedBox(height: 32),
                            ],
                            ..._buildStep(auth.isLoading),
                            if (_submitted && auth.errorMessage != null) ...[
                              const SizedBox(height: 16),
                              Semantics(
                                liveRegion: true,
                                child: Text(auth.errorMessage!,
                                    style: const TextStyle(
                                        color: VendoColors.error)),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FilledButton(
                          onPressed: auth.isLoading ? null : _next,
                          child: auth.isLoading
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2))
                              : Text(_step < 0
                                  ? 'Continuar'
                                  : _step < _lastStep
                                      ? 'Siguiente'
                                      : _joining
                                          ? 'Unirme a la empresa'
                                          : 'Crear cuenta y empresa'),
                        ),
                        if (_step > 0)
                          TextButton.icon(
                            onPressed: auth.isLoading ? null : _back,
                            icon: const Icon(Icons.arrow_back, size: 18),
                            label: const Text('Anterior'),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildStep(bool loading) {
    if (_step < 0) {
      return [
        const Center(child: QuieroLogo(width: 204)),
        const SizedBox(height: 24),
        _heading('Comencemos', 'Crea tu empresa o únete con una invitación.'),
        _modeOption(RegisterMode.createCompany, Icons.storefront_outlined,
            'Crear empresa', 'Registra tu empresa y tu primera tienda.'),
        const SizedBox(height: 12),
        _modeOption(RegisterMode.joinInvite, Icons.mail_outline,
            'Tengo invitación', 'Únete a una empresa existente con un código.'),
      ];
    }
    if (_joining && _step == 0) {
      return [
        const Center(child: QuieroLogo(width: 160)),
        const SizedBox(height: 24),
        _heading('Unirte a una empresa',
            'Pega la liga o el código que te compartieron.'),
        _field(_invite, 'Liga o código de invitación', Icons.link, 16,
            'Ingresa una invitación válida.', loading),
      ];
    }
    if ((_joining && _step == 1) || (!_joining && _step == 0)) {
      return [
        _heading('Tu cuenta', 'Usarás estos datos para entrar a Quiero.'),
        _field(_name, 'Nombre completo', Icons.person_outline, 2,
            'Ingresa tu nombre.', loading),
        const SizedBox(height: 12),
        _field(_username, 'Usuario', Icons.alternate_email, 3,
            'Mínimo 3 caracteres.', loading),
        const SizedBox(height: 12),
        TextFormField(
          controller: _password,
          enabled: !loading,
          obscureText: !_showPassword,
          autofillHints: const [AutofillHints.newPassword],
          decoration: InputDecoration(
            labelText: 'Contraseña',
            helperText: 'Mínimo 8 caracteres',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              tooltip:
                  _showPassword ? 'Ocultar contraseña' : 'Mostrar contraseña',
              onPressed: () => setState(() => _showPassword = !_showPassword),
              icon: Icon(_showPassword
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined),
            ),
          ),
          validator: (value) =>
              (value?.length ?? 0) < 8 ? 'Mínimo 8 caracteres.' : null,
        ),
      ];
    }
    if (_step == 1) {
      return [
        _heading('Tu empresa', 'Registra el nombre de tu empresa.'),
        _field(_company, 'Nombre de tu empresa', Icons.business_outlined, 2,
            'Ingresa el nombre de la empresa.', loading),
      ];
    }
    return [
      _heading('Tu primera tienda',
          'Agrega el nombre de la tienda con la que comenzarás.'),
      _field(_store, 'Nombre de la primera tienda', Icons.storefront_outlined,
          2, 'Ingresa el nombre de la tienda.', loading),
    ];
  }

  Widget _heading(String title, String subtitle) => Padding(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text(subtitle),
          ],
        ),
      );

  Widget _field(TextEditingController controller, String label, IconData icon,
          int minLength, String error, bool loading) =>
      TextFormField(
        controller: controller,
        enabled: !loading,
        autocorrect: false,
        decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
        validator: (value) =>
            (value?.trim().length ?? 0) < minLength ? error : null,
      );

  Widget _modeOption(
      RegisterMode mode, IconData icon, String title, String subtitle) {
    final selected = _mode == mode;
    return Semantics(
      selected: selected,
      child: Material(
        color: selected ? VendoColors.surfaceMuted : VendoColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VendoSpacing.radius),
          side: BorderSide(
              color: selected ? VendoColors.primary : VendoColors.border),
        ),
        child: ListTile(
          leading: Icon(icon, color: selected ? VendoColors.primary : null),
          title: Text(title, style: Theme.of(context).textTheme.titleMedium),
          subtitle: Text(subtitle),
          trailing: Icon(
              selected ? Icons.check_circle : Icons.radio_button_unchecked,
              color:
                  selected ? VendoColors.primary : VendoColors.textSecondary),
          onTap: () => setState(() => _mode = mode),
        ),
      ),
    );
  }
}

class _ProgressSteps extends StatelessWidget {
  const _ProgressSteps({required this.labels, required this.current});

  final List<String> labels;
  final int current;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Paso ${current + 1} de ${labels.length}: ${labels[current]}',
        excludeSemantics: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: i <= current
                          ? VendoColors.primary
                          : VendoColors.background,
                      foregroundColor: i <= current
                          ? VendoColors.onPrimary
                          : VendoColors.textSecondary,
                      child: i < current
                          ? const Icon(Icons.check, size: 17)
                          : Text('${i + 1}'),
                    ),
                    const SizedBox(height: 8),
                    Text(labels[i],
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
          ],
        ),
      );
}
