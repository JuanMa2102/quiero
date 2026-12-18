import 'package:vendo/shared/widgets/quiero_section_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vendo/app/theme/vendo_tokens.dart';
import 'package:vendo/features/auth/presentation/auth_controller.dart';

class StoreSelectorScreen extends ConsumerWidget {
  const StoreSelectorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final session = authState.session;

    return Scaffold(
      appBar: quieroSectionHeader(
        context,
        title: session?.company.name ?? 'Selecciona una tienda',
        actions: [
          TextButton(
            onPressed: () => ref.read(authControllerProvider.notifier).logout(),
            child: const Text('Salir'),
          ),
        ],
      ),
      body: session == null
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.all(VendoSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Elige la tienda en la que vas a operar',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: VendoSpacing.md),
                  Expanded(
                    child: session.stores.isEmpty
                        ? const Center(
                            child: Text(
                              'No tienes tiendas asignadas en esta empresa.',
                            ),
                          )
                        : ListView.separated(
                            itemCount: session.stores.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: VendoSpacing.sm),
                            itemBuilder: (context, index) {
                              final store = session.stores[index];
                              return Card(
                                child: ListTile(
                                  minTileHeight: VendoSpacing.minTouchTarget,
                                  title: Text(store.name),
                                  subtitle:
                                      Text('${store.code} · ${store.role}'),
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: () => ref
                                      .read(authControllerProvider.notifier)
                                      .selectStore(store.id),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
    );
  }
}
