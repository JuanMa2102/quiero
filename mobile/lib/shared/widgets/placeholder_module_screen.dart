import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vendo/app/theme/vendo_tokens.dart';
import 'package:vendo/features/auth/presentation/auth_controller.dart';

class PlaceholderModuleScreen extends ConsumerWidget {
  const PlaceholderModuleScreen({
    super.key,
    required this.title,
    required this.subtitle,
    this.showAccountActions = false,
  });

  final String title;
  final String subtitle;
  final bool showAccountActions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider).session;
    final activeStore = session?.activeStore;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title),
            if (activeStore != null)
              Text(
                '${session!.company.name} · ${activeStore.name}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(VendoSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(VendoSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: VendoSpacing.xs),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            if (showAccountActions && session != null) ...[
              const SizedBox(height: VendoSpacing.lg),
              if (session.stores.length > 1)
                OutlinedButton(
                  onPressed: () {
                    ref.read(authControllerProvider.notifier).clearActiveStore();
                  },
                  child: const Text('Cambiar de tienda'),
                ),
              const SizedBox(height: VendoSpacing.sm),
              OutlinedButton(
                onPressed: () =>
                    ref.read(authControllerProvider.notifier).logout(),
                child: const Text('Cerrar sesión'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
