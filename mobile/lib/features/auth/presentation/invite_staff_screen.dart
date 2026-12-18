import 'package:vendo/shared/widgets/quiero_section_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vendo/features/auth/data/auth_api_client.dart';
import 'package:vendo/features/auth/presentation/auth_controller.dart';

bool canInviteStaff(String? role) => role == 'owner' || role == 'admin';

class InviteStaffScreen extends ConsumerStatefulWidget {
  const InviteStaffScreen({super.key});

  @override
  ConsumerState<InviteStaffScreen> createState() => _InviteStaffScreenState();
}

class _InviteStaffScreenState extends ConsumerState<InviteStaffScreen> {
  static const _shareChannel = MethodChannel('com.eben.vendo/invitation');
  String? _code;
  String? _error;
  bool _creating = false;

  Future<void> _create() async {
    final session = ref.read(authControllerProvider).session;
    final store = session?.activeStore;
    if (_creating ||
        session == null ||
        store == null ||
        !canInviteStaff(session.company.role)) {
      return;
    }
    setState(() {
      _creating = true;
      _error = null;
    });
    try {
      String code;
      try {
        code = await ref.read(authApiClientProvider).createStaffInvitation(
              accessToken: session.accessToken,
              storeId: store.id,
            );
      } on ApiException catch (e) {
        if (e.statusCode != 401) rethrow;
        final fresh = await ref
            .read(authControllerProvider.notifier)
            .refreshSessionIfPossible();
        if (fresh == null) rethrow;
        code = await ref.read(authApiClientProvider).createStaffInvitation(
              accessToken: fresh.accessToken,
              storeId: store.id,
            );
      }
      if (mounted) setState(() => _code = code);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error is ApiException
          ? error.message
          : 'No se pudo crear la invitación. Revisa tu conexión e inténtalo de nuevo.');
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _copy(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Código copiado.')),
    );
  }

  Future<void> _share(String code, String storeName) async {
    final message = 'Te invito a trabajar en $storeName en Quiero. '
        'Abre la app, elige «Tengo invitación» y pega este código:\n\n$code';
    try {
      await _shareChannel.invokeMethod<void>('share', {'message': message});
    } on MissingPluginException {
      await _copy(code);
    } on PlatformException {
      await _copy(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider).session;
    final store = session?.activeStore;
    final code = _code;
    return Scaffold(
      appBar: quieroSectionHeader(context, title: 'Invitar personal'),
      body: store == null || !canInviteStaff(session?.company.role)
          ? const Center(
              child: Text('No tienes permiso para invitar personal.'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(store.name,
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                const Text(
                    'Acceso de cajero a esta tienda. El código dura 72 horas y se puede usar una vez.'),
                const SizedBox(height: 16),
                if (_error != null) ...[
                  Text(_error!,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error)),
                  const SizedBox(height: 12),
                ],
                if (code == null)
                  FilledButton(
                    onPressed: _creating ? null : _create,
                    child: Text(
                        _creating ? 'Creando invitación…' : 'Crear invitación'),
                  )
                else ...[
                  const Text(
                      'En Quiero, la persona debe elegir «Tengo invitación» y pegar este código para crear su cuenta.'),
                  const SizedBox(height: 12),
                  SelectableText(code),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => _share(code, store.name),
                    icon: const Icon(Icons.share_outlined),
                    label: const Text('Compartir invitación'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => _copy(code),
                    icon: const Icon(Icons.copy_outlined),
                    label: const Text('Copiar código'),
                  ),
                ],
              ],
            ),
    );
  }
}
