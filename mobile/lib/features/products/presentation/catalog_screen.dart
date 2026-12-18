import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vendo/app/theme/vendo_tokens.dart';
import 'package:vendo/features/auth/presentation/auth_controller.dart';
import 'package:vendo/features/products/data/catalog_repository.dart';
import 'package:vendo/features/products/domain/catalog_models.dart';
import 'package:vendo/features/products/presentation/catalog_controller.dart';
import 'package:vendo/features/products/presentation/sync_status_screen.dart';
import 'package:vendo/features/sales/presentation/quick_sale_sheets.dart';
import 'package:vendo/shared/widgets/quiero_section_header.dart';

class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  int _lastRequestedLimit = 0;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollCtrl
      ..removeListener(_onScroll)
      ..dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    final position = _scrollCtrl.position;
    if (position.pixels < position.maxScrollExtent - 240) return;
    final filter = ref.read(catalogFilterProvider);
    final loaded = ref.read(storeProductsProvider).valueOrNull;
    if (loaded == null || loaded.length <= filter.limit) return;
    if (_lastRequestedLimit >= filter.limit) return;
    _lastRequestedLimit = filter.limit;
    ref.read(catalogFilterProvider.notifier).loadMore();
  }

  Future<void> _scanInCatalog() async {
    final session = ref.read(authControllerProvider).session;
    final store = session?.activeStore;
    if (session == null || store == null) return;

    final code = await context.push<String>('/scanner');
    if (code == null || !mounted) return;

    final found = await ref.read(catalogRepositoryProvider).findByBarcodeOrSku(
          companyId: session.company.id,
          storeId: store.id,
          code: code,
          includeInactive: true,
        );
    if (!mounted) return;

    if (found != null) {
      await context.push('/inventory/edit/${found.id}');
      return;
    }

    final shouldRegister = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Código no encontrado'),
        content: Text(
          'El código "$code" no está registrado en esta tienda. ¿Quieres crear un producto con este código?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Regresar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Registrar producto'),
          ),
        ],
      ),
    );
    if (shouldRegister == true && mounted) {
      await context.push(
        '/inventory/new?barcode=${Uri.encodeComponent(code)}',
      );
    }
  }

  Future<void> _showNewCategoryDialog() async {
    final session = ref.read(authControllerProvider).session;
    final store = session?.activeStore;
    if (session == null || store == null) return;
    final repository = ref.read(catalogRepositoryProvider);

    final created = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _NewCategoryDialog(
        onSave: (name) => repository.createCategoryOffline(
          companyId: session.company.id,
          storeId: store.id,
          name: name,
        ),
      ),
    );
    if (created == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Categoría guardada en el teléfono.')),
      );
    }
  }

  Future<void> _selectCategoryToDelete(List<CategoryEntity> categories) async {
    final session = ref.read(authControllerProvider).session;
    final store = session?.activeStore;
    if (session == null || store == null) return;

    final category = await showDialog<CategoryEntity>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Eliminar categoría'),
        children: [
          for (final category in categories)
            SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop(category),
              child: Text(category.name),
            ),
        ],
      ),
    );
    if (!mounted || category == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('¿Eliminar «${category.name}»?'),
        content: const Text(
          'Los productos de esta categoría quedarán sin categoría. '
          'Conservarán sus existencias y su historial de ventas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    try {
      await ref.read(catalogRepositoryProvider).deleteCategoryOffline(
            companyId: session.company.id,
            storeId: store.id,
            categoryId: category.id,
          );
      if (!mounted) return;
      if (ref.read(catalogFilterProvider).categoryId == category.id) {
        ref.read(catalogFilterProvider.notifier).setCategory(null);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Categoría eliminada.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo eliminar la categoría.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider).session;
    final activeStore = session?.activeStore;
    final categoriesAsync = ref.watch(storeCategoriesProvider);
    final productsAsync = ref.watch(storeProductsProvider);
    final summary = ref.watch(storeStockSummaryProvider).valueOrNull ??
        emptyCatalogStockSummary;
    final filter = ref.watch(catalogFilterProvider);
    final categories = categoriesAsync.valueOrNull ?? const <CategoryEntity>[];
    final categoryNames = {for (final cat in categories) cat.id: cat.name};

    return Scaffold(
      backgroundColor: const Color(0xFFEDF4FC),
      appBar: quieroSectionHeader(
        context,
        title: 'Almacén',
        storeLabel: (activeStore == null
            ? null
            : '${session!.company.name} · ${activeStore.name}'),
        actions: [
          PopupMenuButton<bool>(
            tooltip: 'Gestionar categorías',
            icon: const Icon(Icons.folder_outlined, color: VendoColors.primary),
            onSelected: (delete) => delete
                ? _selectCategoryToDelete(categories)
                : _showNewCategoryDialog(),
            itemBuilder: (_) => [
              const PopupMenuItem(value: false, child: Text('Nueva categoría')),
              PopupMenuItem(
                value: true,
                enabled: categories.isNotEmpty,
                child: const Text('Eliminar categoría'),
              ),
            ],
          ),
          IconButton(
            tooltip: 'Secciones y Venta rápida',
            icon: const Icon(Icons.bolt_rounded, color: VendoColors.primary),
            onPressed: activeStore == null
                ? null
                : () => showQuickSaleManagerSheet(context),
          ),
          const SyncStatusButton(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: VendoColors.primary,
        foregroundColor: VendoColors.onPrimary,
        onPressed: () => context.push('/inventory/new'),
        icon: const Icon(Icons.add),
        label: const Text('Agregar producto'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              VendoSpacing.lg,
              VendoSpacing.md,
              VendoSpacing.lg,
              VendoSpacing.sm,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x122B4E78),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchCtrl,
                decoration: InputDecoration(
                  hintText: 'Buscar por nombre, código interno o barras',
                  prefixIcon: const Icon(Icons.search),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (filter.query.isNotEmpty)
                        IconButton(
                          tooltip: 'Limpiar búsqueda',
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchCtrl.clear();
                            ref
                                .read(catalogFilterProvider.notifier)
                                .setQuery('');
                          },
                        ),
                      IconButton(
                        tooltip: 'Escanear código',
                        icon: const Icon(Icons.qr_code_scanner),
                        onPressed: _scanInCatalog,
                      ),
                    ],
                  ),
                ),
                onChanged: (value) =>
                    ref.read(catalogFilterProvider.notifier).setQuery(value),
              ),
            ),
          ),
          categoriesAsync.when(
            data: (categories) {
              if (categories.isEmpty) return const SizedBox.shrink();
              return SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: VendoSpacing.lg,
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: VendoSpacing.sm),
                      child: FilterChip(
                        label: const Text('Todas'),
                        selected: filter.categoryId == null,
                        backgroundColor: Colors.white,
                        selectedColor: const Color(0xFFDCEAFE),
                        onSelected: (_) => ref
                            .read(catalogFilterProvider.notifier)
                            .setCategory(null),
                      ),
                    ),
                    ...categories.map(
                      (cat) => Padding(
                        padding: const EdgeInsets.only(right: VendoSpacing.sm),
                        child: FilterChip(
                          label: Text(cat.name),
                          selected: filter.categoryId == cat.id,
                          backgroundColor: Colors.white,
                          selectedColor: const Color(0xFFDCEAFE),
                          onSelected: (_) => ref
                              .read(catalogFilterProvider.notifier)
                              .setCategory(cat.id),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              VendoSpacing.lg,
              VendoSpacing.sm,
              VendoSpacing.lg,
              0,
            ),
            child: _StockSummaryRow(
              summary: summary,
              selectedFilter: filter.stockFilter,
              onSelectFilter: (nextFilter) => ref
                  .read(catalogFilterProvider.notifier)
                  .setStockFilter(nextFilter),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: VendoSpacing.lg),
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Mostrar productos desactivados'),
              value: filter.includeInactive,
              onChanged: (v) => ref
                  .read(catalogFilterProvider.notifier)
                  .setIncludeInactive(v),
            ),
          ),
          Expanded(
            child: productsAsync.when(
              skipLoadingOnReload: true,
              data: (rawProducts) {
                final hasMore = rawProducts.length > filter.limit;
                final products = hasMore
                    ? rawProducts.take(filter.limit).toList()
                    : rawProducts;
                if (products.length <= CatalogFilter.defaultPageSize) {
                  _lastRequestedLimit = 0;
                }
                if (products.isEmpty) {
                  final hasActiveFilter = filter.stockFilter != 'all' ||
                      filter.query.trim().isNotEmpty ||
                      filter.categoryId != null;
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(VendoSpacing.xl),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.inventory_2_outlined,
                            size: 48,
                            color: VendoColors.textSecondary,
                          ),
                          const SizedBox(height: VendoSpacing.md),
                          Text(
                            hasActiveFilter
                                ? 'No hay productos con este filtro'
                                : 'Sin productos registrados en esta tienda',
                            style: Theme.of(context).textTheme.titleMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: VendoSpacing.xs),
                          Text(
                            hasActiveFilter
                                ? 'Prueba cambiando la búsqueda o seleccionando Todos.'
                                : 'Agrega productos con o sin código de barras. Todo se guarda en el teléfono incluso sin internet.',
                            style: Theme.of(context).textTheme.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                          if (filter.stockFilter != 'all') ...[
                            const SizedBox(height: VendoSpacing.md),
                            FilledButton.tonal(
                              onPressed: () => ref
                                  .read(catalogFilterProvider.notifier)
                                  .setStockFilter('all'),
                              child: const Text('Ver todos'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                  itemCount: products.length + 1 + (hasMore ? 1 : 0),
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Text(
                        hasMore
                            ? 'Mostrando ${products.length}+ productos'
                            : (products.length == 1
                                ? '1 producto'
                                : '${products.length} productos'),
                        style: Theme.of(context).textTheme.titleMedium,
                      );
                    }
                    if (hasMore && index == products.length + 1) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      );
                    }
                    final product = products[index - 1];
                    return _ProductListTile(
                      product: product,
                      categoryName: categoryNames[product.categoryId],
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text(err.toString())),
            ),
          ),
        ],
      ),
    );
  }
}

class _NewCategoryDialog extends StatefulWidget {
  const _NewCategoryDialog({required this.onSave});

  final Future<void> Function(String name) onSave;

  @override
  State<_NewCategoryDialog> createState() => _NewCategoryDialogState();
}

class _NewCategoryDialogState extends State<_NewCategoryDialog> {
  final _name = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    FocusScope.of(context).unfocus();
    try {
      await widget.onSave(_name.text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is CatalogValidationException
            ? error.toString()
            : 'No se pudo guardar la categoría. Inténtalo de nuevo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_saving,
        child: AlertDialog(
          title: const Text('Nueva categoría'),
          content: TextField(
            controller: _name,
            autofocus: true,
            readOnly: _saving,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(
              labelText: 'Nombre de la categoría',
              hintText: 'ej. Granos y Semillas',
              errorText: _error,
              errorMaxLines: 3,
            ),
          ),
          actions: [
            TextButton(
              onPressed:
                  _saving ? null : () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Guardando…' : 'Guardar'),
            ),
          ],
        ),
      );
}

class _StockSummaryRow extends StatelessWidget {
  const _StockSummaryRow({
    required this.summary,
    required this.selectedFilter,
    required this.onSelectFilter,
  });

  final CatalogStockSummary summary;
  final String selectedFilter;
  final ValueChanged<String> onSelectFilter;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _StockSummaryCard(
              label: 'Todos',
              count: summary.totalCount,
              icon: Icons.inventory_2_outlined,
              backgroundColor: const Color(0xFFE7F0FD),
              accentColor: VendoColors.primary,
              selected: selectedFilter == 'all',
              onTap: () => onSelectFilter('all'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _StockSummaryCard(
              label: 'Agotados',
              count: summary.outOfStockCount,
              icon: Icons.cancel_outlined,
              backgroundColor: const Color(0xFFFDECEC),
              accentColor: VendoColors.error,
              selected: selectedFilter == 'out_of_stock',
              onTap: () => onSelectFilter(
                selectedFilter == 'out_of_stock' ? 'all' : 'out_of_stock',
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _StockSummaryCard(
              label: 'Por agotarse',
              count: summary.lowStockCount,
              icon: Icons.warning_amber_rounded,
              backgroundColor: const Color(0xFFFEF5D9),
              accentColor: const Color(0xFFB45309),
              selected: selectedFilter == 'low_stock',
              onTap: () => onSelectFilter(
                selectedFilter == 'low_stock' ? 'all' : 'low_stock',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StockSummaryCard extends StatelessWidget {
  const _StockSummaryCard({
    required this.label,
    required this.count,
    required this.icon,
    required this.backgroundColor,
    required this.accentColor,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final IconData icon;
  final Color backgroundColor;
  final Color accentColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final countCaption = count == 1 ? 'producto' : 'productos';
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color:
                  selected ? accentColor : accentColor.withValues(alpha: .18),
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 22, color: accentColor),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: accentColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '$count',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: label == 'Todos'
                            ? VendoColors.textPrimary
                            : accentColor,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      countCaption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        color: VendoColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductListTile extends StatelessWidget {
  const _ProductListTile({required this.product, required this.categoryName});

  final ProductEntity product;
  final String? categoryName;

  @override
  Widget build(BuildContext context) {
    final quantityLabel = formatScaledQuantity(
      product.stockQty,
      product.quantityScale,
      product.unit,
    );
    final priceLabel = formatCentsMxn(product.salePriceCents);

    final bool isOut = product.stockQty <= 0;
    final bool isLow =
        !isOut && (product.isLowStock || product.needsStockReview);

    final String statusLabel =
        isOut ? 'Agotado' : (isLow ? 'Por agotarse' : 'Disponible');
    final IconData statusIcon = isOut
        ? Icons.cancel_outlined
        : (isLow ? Icons.warning_amber_rounded : Icons.check_circle_outline);
    final Color statusColor = isOut
        ? VendoColors.error
        : (isLow ? const Color(0xFFB45309) : VendoColors.success);
    final Color statusBg = isOut
        ? const Color(0xFFFDECEC)
        : (isLow ? const Color(0xFFFEF5D9) : const Color(0xFFE7F8EE));

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.push('/inventory/edit/${product.id}'),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: VendoSpacing.lg,
            vertical: VendoSpacing.md,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFDCE6F2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      product.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: product.isActive
                                ? VendoColors.textPrimary
                                : VendoColors.textSecondary,
                            decoration: product.isActive
                                ? null
                                : TextDecoration.lineThrough,
                          ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    priceLabel,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.barcode != null &&
                                  product.barcode != product.sku
                              ? '${product.sku} · ${product.barcode}'
                              : product.sku,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (categoryName != null) ...[
                          const SizedBox(height: 6),
                          _InventoryPill(
                            label: categoryName!,
                            color: VendoColors.primary,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon, size: 18, color: statusColor),
                        const SizedBox(width: 6),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              statusLabel,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: statusColor,
                                    fontWeight: FontWeight.w800,
                                    height: 1.1,
                                  ),
                            ),
                            Text(
                              quantityLabel,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                color: VendoColors.textPrimary,
                                fontWeight: FontWeight.w600,
                                height: 1.15,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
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

class _InventoryPill extends StatelessWidget {
  const _InventoryPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                )),
      );
}
