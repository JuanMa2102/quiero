import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vendo/app/theme/vendo_tokens.dart';
import 'package:vendo/features/auth/presentation/auth_controller.dart';
import 'package:vendo/features/products/data/catalog_repository.dart';
import 'package:vendo/features/products/domain/catalog_models.dart';
import 'package:vendo/features/products/presentation/catalog_controller.dart';
import 'package:vendo/shared/widgets/quiero_section_header.dart';

class SyncStatusButton extends ConsumerWidget {
  const SyncStatusButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offlineMode = ref.watch(offlineModeProvider).valueOrNull ?? false;
    return Padding(
      padding: const EdgeInsets.only(right: VendoSpacing.sm),
      child: offlineMode
          ? TextButton.icon(
              onPressed: () => context.push('/sync'),
              style: TextButton.styleFrom(
                foregroundColor: VendoColors.warning,
                backgroundColor: VendoColors.warning.withValues(alpha: .12),
                padding: const EdgeInsets.symmetric(
                  horizontal: VendoSpacing.sm,
                  vertical: 4,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Icon(Icons.cloud_off_outlined, size: 16),
              label: const Text('Offline'),
            )
          : TextButton(
              onPressed: () => context.push('/sync'),
              child: const Text('Sincronización'),
            ),
    );
  }
}

class SyncStatusScreen extends ConsumerWidget {
  const SyncStatusScreen({super.key});

  Future<void> _sync(BuildContext context, WidgetRef ref) async {
    await ref.read(catalogSyncControllerProvider.notifier).syncActiveStore();
    if (context.mounted) ref.invalidate(syncConnectionProvider);
  }

  Future<void> _review(
      BuildContext context, WidgetRef ref, ProductSyncConflict conflict) async {
    final repository = ref.read(catalogRepositoryProvider);
    final resolved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _ProductConflictDialog(conflict: conflict, repository: repository),
    );
    if (resolved == true && context.mounted) await _sync(context, ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider).session;
    final store = session?.activeStore;
    final offlineMode = ref.watch(offlineModeProvider).valueOrNull ?? false;
    final reachable = ref.watch(syncConnectionProvider).valueOrNull;
    final queue = ref.watch(storeSyncQueueProvider);
    final lastSync = ref.watch(lastStoreSyncProvider);
    final syncState = ref.watch(catalogSyncControllerProvider);
    final storeRun = syncState.storeId == store?.id ? syncState : null;
    final summary = storeRun?.summary;
    final needsReview = queue.valueOrNull?.needsReview ?? 0;
    final theme = Theme.of(context);

    final (mode, description, icon, color) = offlineMode
        ? (
            'Modo offline activado',
            'La sincronización automática está pausada para ahorrar datos. Puedes seguir trabajando y presionar "Sincronizar ahora" cuando quieras subir cambios pendientes.',
            Icons.cloud_off_rounded,
            VendoColors.warning,
          )
        : switch (reachable) {
            true => (
                'En línea',
                'Quiero puede conectarse al servidor de tu tienda.',
                Icons.cloud_done_outlined,
                VendoColors.success,
              ),
            false => (
                'Sin conexión',
                'El servidor no está disponible. Puedes seguir trabajando y tus cambios se guardarán en este teléfono.',
                Icons.cloud_off_outlined,
                VendoColors.warning,
              ),
            null => (
                'Comprobando conexión',
                'Buscando el servidor de tu tienda.',
                Icons.cloud_outlined,
                VendoColors.primary,
              ),
          };

    return Scaffold(
      appBar: quieroSectionHeader(
        context,
        title: 'Sincronización',
        storeLabel:
            store == null ? null : '${session!.company.name} · ${store.name}',
      ),
      body: ListView(
        padding: const EdgeInsets.all(VendoSpacing.lg),
        children: [
          _SyncCard(
            icon: icon,
            color: color,
            title: mode,
            child: Text(description),
          ),
          const SizedBox(height: VendoSpacing.md),
          _SyncCard(
            icon: Icons.data_saver_on_outlined,
            color: offlineMode ? VendoColors.warning : VendoColors.primary,
            title: 'Modo offline (ahorro de datos)',
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    offlineMode
                        ? 'Activado: no envía ni descarga datos en segundo plano. Usa "Sincronizar ahora" para subir cambios manualmente.'
                        : 'Actívalo para pausar la sincronización automática en segundo plano y evitar gasto continuo de datos.',
                  ),
                ),
                const SizedBox(width: VendoSpacing.sm),
                Switch.adaptive(
                  key: const Key('offline-mode-switch'),
                  value: offlineMode,
                  activeThumbColor: Colors.white,
                  activeTrackColor: VendoColors.warning,
                  onChanged: syncState.isSyncing
                      ? null
                      : (nextValue) => ref
                          .read(catalogSyncControllerProvider.notifier)
                          .setOfflineMode(nextValue),
                ),
              ],
            ),
          ),
          const SizedBox(height: VendoSpacing.md),
          _SyncCard(
            icon: Icons.upload_outlined,
            title: 'Cambios por enviar',
            child: queue.when(
              data: (value) => _PendingChanges(counts: value.pending),
              loading: () => const Text('Consultando cambios guardados…'),
              error: (_, __) =>
                  const Text('No se pudieron consultar los pendientes.'),
            ),
          ),
          const SizedBox(height: VendoSpacing.md),
          _SyncCard(
            icon: Icons.history_outlined,
            title: 'Última sincronización',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                lastSync.when(
                  data: (time) => Text(time == null
                      ? 'Todavía no se ha completado una sincronización.'
                      : _formatSyncTime(context, time)),
                  loading: () => const Text('Consultando fecha…'),
                  error: (_, __) =>
                      const Text('No se pudo consultar la fecha.'),
                ),
                if (summary != null)
                  Text(
                    '${summary.pushedCount} ${summary.pushedCount == 1 ? 'cambio enviado' : 'cambios enviados'} · '
                    '${summary.pulledSales} ${summary.pulledSales == 1 ? 'venta' : 'ventas'}, '
                    '${summary.pulledProducts} ${summary.pulledProducts == 1 ? 'producto' : 'productos'} y '
                    '${summary.pulledCategories} ${summary.pulledCategories == 1 ? 'categoría' : 'categorías'} del servidor',
                    style: theme.textTheme.bodySmall,
                  ),
                if (storeRun?.errorMessage case final message?) ...[
                  const SizedBox(height: VendoSpacing.sm),
                  Text(
                    message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: VendoColors.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (summary != null && summary.productConflicts.isNotEmpty) ...[
            const SizedBox(height: VendoSpacing.md),
            _SyncCard(
              icon: Icons.inventory_2_outlined,
              color: VendoColors.warning,
              title: 'Productos por revisar',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Quiero conservó los productos del teléfono.'),
                  for (final conflict in summary.productConflicts)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(conflict.local.name),
                      subtitle: Text('SKU ${conflict.local.sku}'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: syncState.isSyncing
                          ? null
                          : () => _review(context, ref, conflict),
                    ),
                ],
              ),
            ),
          ],
          if (needsReview > 0) ...[
            const SizedBox(height: VendoSpacing.md),
            _SyncCard(
              icon: Icons.info_outline,
              color: VendoColors.warning,
              title: 'Cambios con incidencias',
              child: Text(needsReview == 1
                  ? '1 cambio no se pudo aplicar en el servidor.'
                  : '$needsReview cambios no se pudieron aplicar en el servidor.'),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(VendoSpacing.lg),
        child: FilledButton.icon(
          onPressed: store == null || syncState.isSyncing
              ? null
              : () => _sync(context, ref),
          icon: syncState.isSyncing
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.sync),
          label: Text(
              syncState.isSyncing ? 'Sincronizando…' : 'Sincronizar ahora'),
        ),
      ),
    );
  }

  String _formatSyncTime(BuildContext context, DateTime time) {
    final local = time.toLocal();
    final date = MaterialLocalizations.of(context).formatMediumDate(local);
    final hour = TimeOfDay.fromDateTime(local).format(context);
    return '$date · $hour';
  }
}

class _ProductConflictDialog extends StatefulWidget {
  const _ProductConflictDialog(
      {required this.conflict, required this.repository});

  final ProductSyncConflict conflict;
  final CatalogRepository repository;

  @override
  State<_ProductConflictDialog> createState() => _ProductConflictDialogState();
}

class _ProductConflictDialogState extends State<_ProductConflictDialog> {
  late final _sku = TextEditingController(text: widget.conflict.local.sku);
  late final _barcode =
      TextEditingController(text: widget.conflict.local.barcode);
  bool? _linkToServer;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _sku.dispose();
    _barcode.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final linkToServer = _linkToServer;
    if (linkToServer == null || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.repository.resolveProductConflict(
        widget.conflict,
        linkToServer: linkToServer,
        sku: _sku.text,
        barcode: _barcode.text,
      );
      if (mounted) Navigator.pop(context, true);
    } on CatalogValidationException catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = error.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'No se pudo guardar la decisión.';
        });
      }
    }
  }

  Widget _productCard(String location, ProductEntity product) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text('$location · ${product.name}'),
      subtitle: Text('SKU ${product.sku}\n'
          '${product.barcode == null ? 'Sin código de barras' : 'Barras ${product.barcode}'}\n'
          'Existencias ${formatScaledQuantity(product.stockQty, product.quantityScale, product.unit)}\n'
          'Precio ${formatCentsMxn(product.salePriceCents)}'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final conflict = widget.conflict;
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        scrollable: true,
        title: const Text('Comparar productos'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _productCard('Teléfono', conflict.local),
            _productCard('Servidor', conflict.remote),
            Text(conflict.pendingSales == 1
                ? '1 venta pendiente'
                : '${conflict.pendingSales} ventas pendientes'),
            const SizedBox(height: VendoSpacing.md),
            OutlinedButton(
              onPressed: !_saving &&
                      conflict.compatibleUnits &&
                      conflict.remote.isActive
                  ? () => setState(() {
                        _linkToServer = true;
                        _error = null;
                      })
                  : null,
              child: const Text('Vincular al producto del servidor'),
            ),
            OutlinedButton(
              onPressed: _saving
                  ? null
                  : () => setState(() {
                        _linkToServer = false;
                        _error = null;
                      }),
              child: const Text('Conservar como producto distinto'),
            ),
            if (_linkToServer == true)
              const Text(
                  'Se usará la ficha y la existencia del servidor. Las ventas y entradas pendientes ajustarán esa existencia. Los precios cobrados y los costos históricos se conservan.'),
            if (_linkToServer == false) ...[
              const SizedBox(height: VendoSpacing.sm),
              TextField(
                  controller: _sku,
                  enabled: !_saving,
                  decoration: const InputDecoration(
                      labelText: 'SKU del producto local')),
              const SizedBox(height: VendoSpacing.sm),
              TextField(
                  controller: _barcode,
                  enabled: !_saving,
                  decoration: const InputDecoration(
                      labelText: 'Código de barras opcional')),
            ],
            if (_error case final error?)
              Padding(
                padding: const EdgeInsets.only(top: VendoSpacing.sm),
                child: Text(error,
                    style: const TextStyle(color: VendoColors.error)),
              ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: _saving ? null : () => Navigator.pop(context),
              child: const Text('Después')),
          FilledButton(
              onPressed: _saving || _linkToServer == null ? null : _save,
              child: Text(_saving ? 'Guardando…' : 'Confirmar')),
        ],
      ),
    );
  }
}

class _PendingChanges extends StatelessWidget {
  const _PendingChanges({required this.counts});

  final Map<String, int> counts;

  @override
  Widget build(BuildContext context) {
    if (counts.isEmpty) return const Text('No tienes cambios pendientes.');

    final grouped = <String, int>{};
    for (final entry in counts.entries) {
      final label = switch (entry.key) {
        'sale_create' || 'sale_cancel' || 'sale_note' => 'Ventas',
        'product_restock' => 'Entradas de inventario',
        'product_create' ||
        'product_update' ||
        'product_deactivate' =>
          'Productos',
        'category_create' ||
        'category_update' ||
        'category_delete' =>
          'Categorías',
        'quick_sale_section_create' ||
        'quick_sale_section_delete' ||
        'quick_sale_product_set' =>
          'Venta rápida',
        'quick_sale_favorite_set' => 'Favoritos',
        _ => 'Otros cambios',
      };
      grouped.update(label, (count) => count + entry.value,
          ifAbsent: () => entry.value);
    }
    final total = grouped.values.fold(0, (sum, count) => sum + count);
    final rows = grouped.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          total == 1 ? '1 cambio pendiente' : '$total cambios pendientes',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: VendoSpacing.xs),
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(top: VendoSpacing.xs),
            child: Row(
              children: [
                Expanded(child: Text(row.key)),
                Text('${row.value}'),
              ],
            ),
          ),
      ],
    );
  }
}

class _SyncCard extends StatelessWidget {
  const _SyncCard({
    required this.icon,
    required this.title,
    required this.child,
    this.color = VendoColors.primary,
  });

  final IconData icon;
  final String title;
  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(VendoSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(VendoSpacing.sm),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .09),
                  borderRadius: BorderRadius.circular(VendoSpacing.md),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: VendoSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: VendoSpacing.xs),
                    child,
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
