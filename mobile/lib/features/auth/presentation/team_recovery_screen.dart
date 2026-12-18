import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vendo/app/theme/vendo_tokens.dart';
import 'package:vendo/features/auth/data/auth_api_client.dart';
import 'package:vendo/features/auth/domain/auth_models.dart';
import 'package:vendo/features/auth/presentation/auth_controller.dart';
import 'package:vendo/features/auth/presentation/invite_staff_screen.dart';
import 'package:vendo/shared/widgets/quiero_section_header.dart';

class TeamRecoveryScreen extends ConsumerStatefulWidget {
  const TeamRecoveryScreen({super.key});

  @override
  ConsumerState<TeamRecoveryScreen> createState() => _TeamRecoveryScreenState();
}

class _TeamRecoveryScreenState extends ConsumerState<TeamRecoveryScreen> {
  static const _shareChannel = MethodChannel('com.eben.vendo/invitation');
  List<CompanyMemberSummary>? _members;
  String? _error;
  bool _loading = true;
  String? _generatingForUserId;
  String? _removingUserId;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadMembers);
  }

  Future<void> _loadMembers() async {
    final session = ref.read(authControllerProvider).session;
    if (session == null || !canInviteStaff(session.company.role)) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list =
          await ref.read(authControllerProvider.notifier).fetchCompanyMembers();
      if (!mounted) return;
      setState(() {
        _members = list.where((m) => m.isActive).toList();
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error is ApiException
            ? error.message
            : 'No se pudo cargar el equipo. Revisa tu conexión e inténtalo de nuevo.';
      });
    }
  }

  Future<void> _generateCode(CompanyMemberSummary member) async {
    if (_generatingForUserId != null || _removingUserId != null) return;
    setState(() => _generatingForUserId = member.userId);
    try {
      final result = await ref
          .read(authControllerProvider.notifier)
          .createMemberPasswordResetCode(member.userId);
      if (!mounted) return;
      setState(() => _generatingForUserId = null);
      await _showCodeDialog(result);
    } catch (error) {
      if (!mounted) return;
      setState(() => _generatingForUserId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiException
                ? error.message
                : 'No se pudo generar el código. Revisa tu conexión.',
          ),
        ),
      );
    }
  }

  Future<void> _confirmAndRemoveMember(
    CompanyMemberSummary member,
    String companyName,
  ) async {
    if (_generatingForUserId != null || _removingUserId != null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Eliminar a ${member.fullName}'),
        content: Text(
          '¿Seguro que deseas eliminar a @${member.username} de $companyName? '
          'Perderá acceso de inmediato en todos sus dispositivos, pero se conservará el historial de ventas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: VendoColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _removingUserId = member.userId);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .removeCompanyMember(member.userId);
      if (!mounted) return;
      setState(() {
        _removingUserId = null;
        _members = _members
            ?.where((existing) => existing.userId != member.userId)
            .toList();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${member.fullName} fue eliminado del equipo.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _removingUserId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiException
                ? error.message
                : 'No se pudo eliminar al usuario. Revisa tu conexión.',
          ),
        ),
      );
    }
  }

  Future<void> _copy(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Código copiado.')),
    );
  }

  Future<void> _share(PasswordResetCodeResult result) async {
    final message =
        'Tu código temporal para recuperar acceso a Quiero (usuario "${result.username}") es:\n\n'
        '${result.resetCode}\n\n'
        'Abre Quiero, toca "¿Olvidaste tu contraseña?" y úsalo en los próximos ${result.expiresInMinutes} minutos.';
    try {
      await _shareChannel.invokeMethod<void>('share', {'message': message});
    } on MissingPluginException {
      await _copy(result.resetCode);
    } on PlatformException {
      await _copy(result.resetCode);
    }
  }

  Future<void> _showCodeDialog(PasswordResetCodeResult result) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Código para ${result.fullName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Usuario: @${result.username}',
              style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                    color: VendoColors.textSecondary,
                  ),
            ),
            const SizedBox(height: VendoSpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: VendoSpacing.md,
                vertical: VendoSpacing.md,
              ),
              decoration: BoxDecoration(
                color: VendoColors.surfaceMuted,
                borderRadius: BorderRadius.circular(VendoSpacing.md),
              ),
              child: SelectableText(
                result.resetCode,
                textAlign: TextAlign.center,
                style:
                    Theme.of(dialogContext).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                        ),
              ),
            ),
            const SizedBox(height: VendoSpacing.md),
            Text(
              'Válido por ${result.expiresInMinutes} minutos y para un solo uso. '
              'El usuario debe ir a "¿Olvidaste tu contraseña?" en el inicio de sesión.',
              style: Theme.of(dialogContext).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () => _copy(result.resetCode),
            icon: const Icon(Icons.copy_outlined, size: 18),
            label: const Text('Copiar'),
          ),
          FilledButton.icon(
            onPressed: () => _share(result),
            icon: const Icon(Icons.share_outlined, size: 18),
            label: const Text('Compartir'),
          ),
        ],
      ),
    );
  }

  String _roleLabel(String role) => switch (role) {
        'owner' => 'Dueño',
        'admin' => 'Administrador',
        _ => 'Personal',
      };

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider).session;
    final myRole = session?.company.role;
    final hasAccess = session != null && canInviteStaff(myRole);

    return Scaffold(
      appBar: quieroSectionHeader(
        context,
        title: 'Equipo y accesos',
        storeLabel: session?.company.name,
      ),
      backgroundColor: quieroSectionBackground,
      body: !hasAccess
          ? const Center(
              child: Text(
                'Solo dueños o administradores pueden gestionar el equipo.',
              ),
            )
          : _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(VendoSpacing.lg),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: VendoColors.error),
                            ),
                            const SizedBox(height: VendoSpacing.md),
                            FilledButton(
                              onPressed: _loadMembers,
                              child: const Text('Reintentar'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.all(VendoSpacing.lg),
                      children: [
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(VendoSpacing.md),
                            child: Text(
                              'Genera un código temporal de un solo uso (30 minutos) para recuperar contraseñas o elimina integrantes para revocar su acceso al instante.',
                            ),
                          ),
                        ),
                        const SizedBox(height: VendoSpacing.md),
                        if (_members == null || _members!.isEmpty)
                          const Card(
                            child: Padding(
                              padding: EdgeInsets.all(VendoSpacing.lg),
                              child: Text('No hay miembros activos.'),
                            ),
                          )
                        else
                          for (final member in _members!)
                            Builder(
                              builder: (context) {
                                final isMe = member.userId == session.user.id;
                                final restricted =
                                    member.companyRole == 'owner' &&
                                        myRole != 'owner';
                                final canReset = !isMe && !restricted;
                                final canRemove = !isMe && myRole == 'owner';
                                final busyCode =
                                    _generatingForUserId == member.userId;
                                final busyDelete =
                                    _removingUserId == member.userId;
                                final anyBusy = _generatingForUserId != null ||
                                    _removingUserId != null;
                                return Padding(
                                  padding: const EdgeInsets.only(
                                      bottom: VendoSpacing.sm),
                                  child: Card(
                                    child: Padding(
                                      padding:
                                          const EdgeInsets.all(VendoSpacing.md),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              CircleAvatar(
                                                backgroundColor:
                                                    VendoColors.surfaceMuted,
                                                child: Text(
                                                  member.fullName.isEmpty
                                                      ? '?'
                                                      : member.fullName[0]
                                                          .toUpperCase(),
                                                ),
                                              ),
                                              const SizedBox(
                                                  width: VendoSpacing.md),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      member.fullName,
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .titleSmall,
                                                    ),
                                                    Text(
                                                      '@${member.username} · ${_roleLabel(member.companyRole)}',
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .bodySmall,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              if (!canReset && !canRemove)
                                                Text(
                                                  isMe ? 'Tu cuenta' : 'Dueño',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .bodySmall,
                                                ),
                                            ],
                                          ),
                                          if (canReset || canRemove) ...[
                                            const SizedBox(
                                                height: VendoSpacing.sm),
                                            Wrap(
                                              spacing: VendoSpacing.sm,
                                              runSpacing: VendoSpacing.xs,
                                              children: [
                                                if (canReset)
                                                  OutlinedButton.icon(
                                                    onPressed: anyBusy
                                                        ? null
                                                        : () => _generateCode(
                                                            member),
                                                    icon: const Icon(
                                                      Icons.vpn_key_outlined,
                                                      size: 16,
                                                    ),
                                                    label: Text(
                                                      busyCode
                                                          ? 'Generando…'
                                                          : 'Generar código',
                                                    ),
                                                  ),
                                                if (canRemove)
                                                  OutlinedButton.icon(
                                                    style: OutlinedButton
                                                        .styleFrom(
                                                      foregroundColor:
                                                          VendoColors.error,
                                                    ),
                                                    onPressed: anyBusy
                                                        ? null
                                                        : () =>
                                                            _confirmAndRemoveMember(
                                                              member,
                                                              session
                                                                  .company.name,
                                                            ),
                                                    icon: const Icon(
                                                      Icons.delete_outline,
                                                      size: 16,
                                                    ),
                                                    label: Text(
                                                      busyDelete
                                                          ? 'Eliminando…'
                                                          : 'Eliminar',
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                      ],
                    ),
    );
  }
}
