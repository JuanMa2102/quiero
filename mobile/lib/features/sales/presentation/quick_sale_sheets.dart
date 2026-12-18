import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vendo/app/theme/vendo_tokens.dart';
import 'package:vendo/features/auth/presentation/auth_controller.dart';
import 'package:vendo/features/products/domain/catalog_models.dart';
import 'package:vendo/features/sales/domain/sale_models.dart';
import 'package:vendo/features/sales/presentation/sales_controller.dart';

const _sheetCanvasBg = Color(0xFFEDF4FC);
const _sheetCardShadow = [
  BoxShadow(color: Color(0x142B4E78), blurRadius: 16, offset: Offset(0, 6)),
];
const int _quickSalePageSize = 40;

/// Modal de Venta rápida para agregar un producto y volver automáticamente a Nueva venta.
Future<void> showQuickSalePickerSheet(
  BuildContext context, {
  required Future<void> Function(ProductEntity product) onTapProduct,
  required Future<void> Function(ProductEntity product) onToggleFavorite,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final size = MediaQuery.sizeOf(dialogContext);
      return Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 560,
            maxHeight: size.height * 0.8,
          ),
          child: _QuickSalePickerSheet(
            onTapProduct: onTapProduct,
            onToggleFavorite: onToggleFavorite,
          ),
        ),
      );
    },
  );
}

/// Pantalla modal de configuración de Secciones y Venta rápida.
Future<void> showQuickSaleManagerSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: _sheetCanvasBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) => SizedBox(
      height: MediaQuery.sizeOf(sheetCtx).height,
      child: const _QuickSaleManagerSheet(),
    ),
  );
}

const _quickSectionEmojiPresets = <String>[
  '🍬',
  '💊',
  '🧨',
  '🍿',
  '🥤',
  '🍦',
  '🥖',
  '⚡',
];

const _quickEmojiAll = <String>[
  '🍬',
  '🍭',
  '🍫',
  '🍪',
  '🍩',
  '🍿',
  '🥨',
  '🍦',
  '🥤',
  '🧃',
  '🧋',
  '☕',
  '🍵',
  '🥛',
  '🍺',
  '🧊',
  '🍞',
  '🥐',
  '🥖',
  '🥚',
  '🧀',
  '🍕',
  '🌮',
  '🥫',
  '🍎',
  '🍌',
  '🥑',
  '🌶️',
  '💊',
  '🩹',
  '🩺',
  '🧴',
  '🧼',
  '🧻',
  '🪥',
  '🧹',
  '🧨',
  '🎉',
  '🎁',
  '🎈',
  '⚡',
  '🔥',
  '⭐',
  '🏷️',
  '📦',
  '🛍️',
  '🛒',
  '🔋',
  '🕯️',
  '🐶',
];

const _quickEmojiCatalog = <({String category, List<String> emojis})>[
  (category: 'Todos', emojis: _quickEmojiAll),
  (
    category: 'Dulces',
    emojis: [
      '🍬',
      '🍭',
      '🍫',
      '🍪',
      '🍩',
      '🍰',
      '🧁',
      '🍿',
      '🥨',
      '🥜',
      '🍦',
      '🍧',
    ],
  ),
  (
    category: 'Bebidas',
    emojis: ['🥤', '🧃', '🧋', '☕', '🍵', '🥛', '🍺', '🍷', '🧊', '🍾'],
  ),
  (
    category: 'Comida',
    emojis: [
      '🍞',
      '🥐',
      '🥖',
      '🥚',
      '🧀',
      '🥓',
      '🍗',
      '🍕',
      '🌮',
      '🌯',
      '🍚',
      '🍝',
      '🥫',
      '🍎',
      '🍌',
      '🥑',
      '🍅',
      '🌶️',
    ],
  ),
  (
    category: 'Farmacia',
    emojis: ['💊', '🩹', '🩺', '🧴', '🧼', '🧻', '🪥', '🧽', '🧹', '🧺'],
  ),
  (
    category: 'Varios',
    emojis: [
      '🧨',
      '🎉',
      '🎁',
      '🎈',
      '⚡',
      '🔥',
      '⭐',
      '🏷️',
      '📦',
      '🛍️',
      '🛒',
      '🖊️',
      '📓',
      '🔋',
      '🕯️',
      '🐶',
      '🐱',
    ],
  ),
];

/// Diálogo reutilizable para crear una nueva sección de Venta rápida.
Future<QuickSaleSection?> showCreateQuickSaleSectionDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final session = ref.read(authControllerProvider).session;
  final store = session?.activeStore;
  if (session == null || store == null) return null;

  return showDialog<QuickSaleSection>(
    context: context,
    builder: (_) => _CreateQuickSaleSectionDialog(
      onCreate: (name, iconEmoji) =>
          ref.read(salesRepositoryProvider).createQuickSaleSection(
                companyId: session.company.id,
                storeId: store.id,
                name: name,
                iconEmoji: iconEmoji,
              ),
    ),
  );
}

class _CreateQuickSaleSectionDialog extends StatefulWidget {
  const _CreateQuickSaleSectionDialog({required this.onCreate});

  final Future<QuickSaleSection> Function(String name, String? iconEmoji)
      onCreate;

  @override
  State<_CreateQuickSaleSectionDialog> createState() =>
      _CreateQuickSaleSectionDialogState();
}

class _CreateQuickSaleSectionDialogState
    extends State<_CreateQuickSaleSectionDialog> {
  final _nameCtrl = TextEditingController();
  String _selectedEmoji = '';
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _openEmojiCatalog() async {
    if (_saving) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = await showDialog<String>(
      context: context,
      builder: (_) => _EmojiCatalogDialog(initialEmoji: _selectedEmoji),
    );
    if (picked != null && mounted) {
      setState(() => _selectedEmoji = picked);
    }
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final section = await widget.onCreate(
        _nameCtrl.text,
        _selectedEmoji.isEmpty ? null : _selectedEmoji,
      );
      if (mounted) Navigator.of(context).pop(section);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        scrollable: true,
        title: const Text('Nueva sección de venta rápida'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Tooltip(
                  message: 'Elegir emoji',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _saving ? null : _openEmojiCatalog,
                    child: Container(
                      width: 64,
                      height: 56,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _selectedEmoji.isEmpty
                              ? const Color(0xFFCBD5E1)
                              : VendoColors.primary,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _selectedEmoji.isEmpty ? '➕' : _selectedEmoji,
                            style: TextStyle(
                              fontSize: _selectedEmoji.isEmpty ? 18 : 24,
                            ),
                          ),
                          Text(
                            'Ícono',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 10,
                              color: VendoColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _nameCtrl,
                    autofocus: true,
                    maxLength: 60,
                    readOnly: _saving,
                    decoration: InputDecoration(
                      labelText: 'Nombre de la sección',
                      hintText:
                          'ej. Medicina, Mesa enfrente, Pirotecnia, Dulces',
                      errorText: _error,
                      errorMaxLines: 2,
                    ),
                    onSubmitted: (_) => _submit(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Elige un emoji:',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                TextButton.icon(
                  onPressed: _saving ? null : _openEmojiCatalog,
                  icon: const Icon(Icons.emoji_emotions_outlined, size: 16),
                  label: const Text('Ver todos'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final emoji in _quickSectionEmojiPresets)
                  ChoiceChip(
                    label: Text(emoji, style: const TextStyle(fontSize: 16)),
                    selected: _selectedEmoji == emoji,
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    onSelected: _saving
                        ? null
                        : (selected) {
                            setState(() {
                              _selectedEmoji = selected ? emoji : '';
                            });
                          },
                  ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: Text(_saving ? 'Guardando…' : 'Crear sección'),
          ),
        ],
      ),
    );
  }
}

class _QuickSalePickerSheet extends ConsumerStatefulWidget {
  const _QuickSalePickerSheet({
    required this.onTapProduct,
    required this.onToggleFavorite,
  });

  final Future<void> Function(ProductEntity product) onTapProduct;
  final Future<void> Function(ProductEntity product) onToggleFavorite;

  @override
  ConsumerState<_QuickSalePickerSheet> createState() =>
      _QuickSalePickerSheetState();
}

class _QuickSalePickerSheetState extends ConsumerState<_QuickSalePickerSheet> {
  final _scrollCtrl = ScrollController();
  String _search = '';
  int _limit = _quickSalePageSize;
  int _lastRequestedLimit = 0;
  List<QuickSaleProduct>? _cachedItems;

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
    super.dispose();
  }

  void _resetPagination() {
    _limit = _quickSalePageSize;
    _lastRequestedLimit = 0;
    _cachedItems = null;
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.jumpTo(0);
    }
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    final pos = _scrollCtrl.position;
    if (pos.pixels < pos.maxScrollExtent - 200) return;
    if (_cachedItems == null || _cachedItems!.length <= _limit) return;
    if (_lastRequestedLimit >= _limit) return;
    _lastRequestedLimit = _limit;
    setState(() => _limit += _quickSalePageSize);
  }

  void _selectFilter(String filter) {
    ref.read(quickSaleFilterProvider.notifier).state = filter;
    setState(_resetPagination);
  }

  Future<void> _showAllPickerSections(
    List<QuickSaleSection> sections,
    String effectiveFilter,
  ) {
    return showDialog<void>(
      context: context,
      builder: (dialogCtx) => Consumer(
        builder: (ctx, dialogRef, _) {
          final counts =
              dialogRef.watch(quickSaleFilterCountsProvider).valueOrNull ??
                  emptyQuickSaleFilterCounts;
          final cards = <Widget>[
            _SectionGridCard(
              emoji: '⭐',
              title: 'Favoritos',
              productCount: counts.favoritesCount,
              selected: effectiveFilter == 'favorites',
              onTap: () {
                _selectFilter('favorites');
                Navigator.of(dialogCtx).pop();
              },
            ),
            _SectionGridCard(
              emoji: '⚡',
              title: 'En venta rápida',
              productCount: counts.configuredCount,
              selected: effectiveFilter == 'configured',
              onTap: () {
                _selectFilter('configured');
                Navigator.of(dialogCtx).pop();
              },
            ),
            for (final section in sections)
              _SectionGridCard(
                emoji: section.iconEmoji,
                title: section.name,
                productCount: counts.bySectionId[section.id] ?? 0,
                selected: effectiveFilter == 'sec:${section.id}',
                onTap: () {
                  _selectFilter('sec:${section.id}');
                  Navigator.of(dialogCtx).pop();
                },
              ),
            _SectionGridCard(
              emoji: '🏷️',
              title: 'Sin código',
              productCount: counts.noBarcodeCount,
              selected: effectiveFilter == 'no_barcode',
              onTap: () {
                _selectFilter('no_barcode');
                Navigator.of(dialogCtx).pop();
              },
            ),
            _SectionGridCard(
              emoji: '🔥',
              title: 'Frecuentes',
              productCount: counts.allActiveCount,
              selected: effectiveFilter == 'frequent',
              onTap: () {
                _selectFilter('frequent');
                Navigator.of(dialogCtx).pop();
              },
            ),
          ];

          return _AllSectionsCardsDialog(
            title: 'Todas las secciones',
            cards: cards,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cart = ref.watch(salesCartControllerProvider);
    final sections =
        ref.watch(quickSaleSectionsProvider).valueOrNull ?? const [];
    final selectedFilter = ref.watch(quickSaleFilterProvider);
    final validSectionIds = {for (final s in sections) s.id};
    final effectiveFilter = selectedFilter.startsWith('sec:') &&
            !validSectionIds.contains(selectedFilter.substring(4))
        ? 'favorites'
        : selectedFilter;
    final pageAsync = ref.watch(
      quickSalePageProvider(
        (
          query: _search,
          filter: effectiveFilter,
          sortMode: 'picker',
          limit: _limit,
        ),
      ),
    );
    final cartQtyByProduct = {
      for (final item in cart.items) item.productId: item,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
          child: Row(
            children: [
              const Icon(
                Icons.flash_on_outlined,
                size: 20,
                color: VendoColors.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Venta rápida',
                  style: theme.textTheme.titleLarge,
                ),
              ),
              TextButton.icon(
                onPressed: () => showQuickSaleManagerSheet(context),
                icon: const Icon(Icons.tune, size: 18),
                label: const Text('Secciones'),
              ),
              IconButton(
                tooltip: 'Cerrar',
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Buscar en venta rápida...',
              prefixIcon: Icon(Icons.search),
              isDense: true,
            ),
            onChanged: (value) => setState(() {
              _search = value.trim().toLowerCase();
              _resetPagination();
            }),
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _QuickFilterChip(
                        label: 'Favoritos',
                        icon: Icons.star_border_rounded,
                        selected: effectiveFilter == 'favorites',
                        onSelected: () => _selectFilter('favorites'),
                      ),
                      const SizedBox(width: 6),
                      _QuickFilterChip(
                        label: 'En venta rápida',
                        icon: Icons.flash_on_outlined,
                        selected: effectiveFilter == 'configured',
                        onSelected: () => _selectFilter('configured'),
                      ),
                      for (final section in sections) ...[
                        const SizedBox(width: 6),
                        _QuickFilterChip(
                          label: section.name,
                          emoji: section.iconEmoji,
                          selected: effectiveFilter == 'sec:${section.id}',
                          onSelected: () => _selectFilter('sec:${section.id}'),
                        ),
                      ],
                      const SizedBox(width: 6),
                      _QuickFilterChip(
                        label: 'Sin código',
                        icon: Icons.label_off_outlined,
                        selected: effectiveFilter == 'no_barcode',
                        onSelected: () => _selectFilter('no_barcode'),
                      ),
                      const SizedBox(width: 6),
                      _QuickFilterChip(
                        label: 'Frecuentes',
                        icon: Icons.trending_up,
                        selected: effectiveFilter == 'frequent',
                        onSelected: () => _selectFilter('frequent'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _AllSectionsButton(
                tooltip: 'Ver todas las secciones',
                onPressed: () =>
                    _showAllPickerSections(sections, effectiveFilter),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Builder(
            builder: (context) {
              if (pageAsync.hasValue) {
                _cachedItems = pageAsync.value;
              }
              if (pageAsync.hasError && _cachedItems == null) {
                return Center(
                  child: Text(
                    'No se pudieron cargar los productos.',
                    style: theme.textTheme.bodySmall,
                  ),
                );
              }
              final rawVisible = _cachedItems;
              if (rawVisible == null) {
                return const Center(child: CircularProgressIndicator());
              }
              final hasMore = rawVisible.length > _limit;
              final visible =
                  hasMore ? rawVisible.take(_limit).toList() : rawVisible;
              if (!hasMore) {
                _lastRequestedLimit = _limit;
              }

              if (visible.isEmpty) {
                final isFavTab = effectiveFilter == 'favorites';
                final isSectionTab = effectiveFilter.startsWith('sec:');
                return Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isFavTab
                              ? Icons.star_outline_rounded
                              : Icons.inventory_2_outlined,
                          size: 36,
                          color: VendoColors.textSecondary,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isFavTab
                              ? 'Aún no tienes favoritos'
                              : (isSectionTab
                                  ? 'Sin productos en esta sección'
                                  : 'Sin productos para mostrar'),
                          style: theme.textTheme.titleMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isFavTab
                              ? 'Marca dulces, medicinas o sueltos como favoritos y se ordenarán automáticamente conforme se apliquen en tus ventas.'
                              : 'Configura productos en Venta rápida desde su ficha o toca Secciones arriba.',
                          style: theme.textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            if (isFavTab)
                              OutlinedButton.icon(
                                onPressed: () {
                                  ref
                                      .read(quickSaleFilterProvider.notifier)
                                      .state = 'no_barcode';
                                  setState(_resetPagination);
                                },
                                icon: const Icon(
                                  Icons.label_off_outlined,
                                  size: 16,
                                ),
                                label: const Text('Ver sin código'),
                              ),
                            FilledButton.tonalIcon(
                              onPressed: () =>
                                  showQuickSaleManagerSheet(context),
                              icon: const Icon(Icons.tune, size: 16),
                              label: const Text('Configurar en Venta rápida'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }

              return LayoutBuilder(
                builder: (_, constraints) {
                  final columns = constraints.maxWidth >= 560 ? 4 : 3;
                  return GridView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    itemCount: visible.length + (hasMore ? 1 : 0),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      mainAxisExtent: 98,
                    ),
                    itemBuilder: (_, index) {
                      if (hasMore && index == visible.length) {
                        return const Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        );
                      }
                      final entry = visible[index];
                      return _QuickSaleTile(
                        entry: entry,
                        cartItem: cartQtyByProduct[entry.product.id],
                        onTap: () async {
                          final navigator = Navigator.of(context);
                          await widget.onTapProduct(entry.product);
                          if (mounted) {
                            navigator.pop();
                          }
                        },
                        onLongPress: () =>
                            widget.onToggleFavorite(entry.product),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          decoration: const BoxDecoration(
            color: VendoColors.surface,
            border: Border(top: BorderSide(color: VendoColors.border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      cart.isEmpty
                          ? 'Toca un producto para agregarlo'
                          : (cart.items.length == 1
                              ? '1 producto en carrito'
                              : '${cart.items.length} productos en carrito'),
                      style: theme.textTheme.bodySmall,
                    ),
                    Text(
                      'Total ${formatCentsMxn(cart.totalCents)}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cerrar'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickFilterChip extends StatelessWidget {
  const _QuickFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    this.icon,
    this.emoji,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;
  final IconData? icon;
  final String? emoji;

  @override
  Widget build(BuildContext context) {
    final trimmedEmoji = emoji?.trim() ?? '';
    return ChoiceChip(
      visualDensity: VisualDensity.compact,
      showCheckmark: false,
      selectedColor: const Color(0xFFE0ECFF),
      backgroundColor: Colors.white,
      side: BorderSide(
        color: selected ? const Color(0xFFBFD7FA) : const Color(0xFFE2E8F0),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      labelStyle: TextStyle(
        color: selected ? VendoColors.primary : VendoColors.textPrimary,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trimmedEmoji.isNotEmpty) ...[
            Text(trimmedEmoji, style: const TextStyle(fontSize: 15)),
            const SizedBox(width: 5),
          ] else if (icon != null) ...[
            Icon(
              icon,
              size: 16,
              color: selected ? VendoColors.primary : VendoColors.textSecondary,
            ),
            const SizedBox(width: 5),
          ],
          Text(label),
        ],
      ),
      selected: selected,
      onSelected: (_) => onSelected(),
    );
  }
}

class _AllSectionsButton extends StatelessWidget {
  const _AllSectionsButton({
    required this.onPressed,
    required this.tooltip,
  });

  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(
        side: BorderSide(color: Color(0xFFD8E4F3)),
      ),
      child: IconButton(
        tooltip: tooltip,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints.tightFor(width: 36, height: 36),
        padding: EdgeInsets.zero,
        icon: const Icon(
          Icons.grid_view_rounded,
          size: 18,
          color: VendoColors.textSecondary,
        ),
        onPressed: onPressed,
      ),
    );
  }
}

class _QuickSaleTile extends StatelessWidget {
  const _QuickSaleTile({
    required this.entry,
    required this.cartItem,
    required this.onTap,
    required this.onLongPress,
  });

  final QuickSaleProduct entry;
  final CartItem? cartItem;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final product = entry.product;
    final outOfStock = product.stockQty <= 0;
    final inCart = cartItem != null;
    final cartLabel = inCart
        ? (cartItem!.quantityScale > 1
            ? formatScaledQuantity(
                cartItem!.quantity,
                cartItem!.quantityScale,
                cartItem!.unit,
              )
            : 'x${cartItem!.quantity}')
        : null;

    return Material(
      color: outOfStock
          ? const Color(0xFFF3F4F6)
          : (inCart ? const Color(0xFFEFF6FF) : const Color(0xFFF8FAFC)),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: outOfStock ? null : onTap,
        onLongPress: onLongPress,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: inCart ? VendoColors.primary : const Color(0xFFD8E4F3),
              width: inCart ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    entry.isFavorite
                        ? Icons.star_rounded
                        : Icons.inventory_2_outlined,
                    size: 17,
                    color: entry.isFavorite
                        ? const Color(0xFFD97706)
                        : (outOfStock
                            ? VendoColors.textSecondary
                            : VendoColors.primary),
                  ),
                  const Spacer(),
                  if (cartLabel != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: VendoColors.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        cartLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: VendoColors.onPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    )
                  else if (outOfStock)
                    Text(
                      'Agotado',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: VendoColors.warning,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
              const Spacer(),
              Text(
                product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                  color: outOfStock
                      ? VendoColors.textSecondary
                      : VendoColors.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                formatCentsMxn(product.salePriceCents),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: outOfStock
                      ? VendoColors.textSecondary
                      : VendoColors.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickSaleManagerSheet extends ConsumerStatefulWidget {
  const _QuickSaleManagerSheet();

  @override
  ConsumerState<_QuickSaleManagerSheet> createState() =>
      _QuickSaleManagerSheetState();
}

class _QuickSaleManagerSheetState
    extends ConsumerState<_QuickSaleManagerSheet> {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  String _query = '';
  String _filter = 'all';
  int _limit = _quickSalePageSize;
  int _lastRequestedLimit = 0;
  List<QuickSaleProduct>? _cachedItems;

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

  void _resetPagination() {
    _limit = _quickSalePageSize;
    _lastRequestedLimit = 0;
    _cachedItems = null;
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.jumpTo(0);
    }
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    final pos = _scrollCtrl.position;
    if (pos.pixels < pos.maxScrollExtent - 240) return;
    if (_cachedItems == null || _cachedItems!.length <= _limit) return;
    if (_lastRequestedLimit >= _limit) return;
    _lastRequestedLimit = _limit;
    setState(() => _limit += _quickSalePageSize);
  }

  Future<void> _createSection() async {
    final created = await showCreateQuickSaleSectionDialog(context, ref);
    if (created != null && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Sección de venta rápida creada.')),
        );
    }
  }

  Future<void> _deleteSection(QuickSaleSection section) async {
    final session = ref.read(authControllerProvider).session;
    final store = session?.activeStore;
    if (session == null || store == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('¿Eliminar «${section.name}»?'),
        content: const Text(
          'Los productos asignados seguirán en tu catálogo y sus favoritos no se perderán.',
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
    if (confirmed != true) return;
    await ref.read(salesRepositoryProvider).deleteQuickSaleSection(
          companyId: session.company.id,
          storeId: store.id,
          sectionId: section.id,
        );
    if (mounted && _filter == 'sec:${section.id}') {
      setState(() {
        _filter = 'all';
        _resetPagination();
      });
    }
  }

  Future<void> _showAllManagerSections(List<QuickSaleSection> sections) {
    return showDialog<void>(
      context: context,
      builder: (dialogCtx) => Consumer(
        builder: (ctx, dialogRef, _) {
          final counts =
              dialogRef.watch(quickSaleFilterCountsProvider).valueOrNull ??
                  emptyQuickSaleFilterCounts;
          final cards = <Widget>[
            for (final section in sections)
              _SectionGridCard(
                emoji: section.iconEmoji,
                title: section.name,
                productCount: counts.bySectionId[section.id] ?? 0,
                selected: _filter == 'sec:${section.id}',
                onTap: () {
                  setState(() {
                    _filter = 'sec:${section.id}';
                    _resetPagination();
                  });
                  Navigator.of(dialogCtx).pop();
                },
                onDelete: () async {
                  Navigator.of(dialogCtx).pop();
                  await _deleteSection(section);
                },
              ),
          ];

          return _AllSectionsCardsDialog(
            title: 'Todas las secciones',
            emptyMessage: 'Aún no has creado secciones.',
            cards: cards,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider).session;
    final store = session?.activeStore;
    final sections =
        ref.watch(quickSaleSectionsProvider).valueOrNull ?? const [];
    final quickAsync = ref.watch(
      quickSalePageProvider(
        (
          query: _query,
          filter: _filter,
          sortMode: 'manager',
          limit: _limit,
        ),
      ),
    );
    final theme = Theme.of(context);
    final validSectionIds = {for (final s in sections) s.id};

    return Container(
      color: _sheetCanvasBg,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            14,
            16,
            12 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Secciones y Venta rápida',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: VendoColors.textPrimary,
                      ),
                    ),
                  ),
                  Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    elevation: 1,
                    child: IconButton(
                      tooltip: 'Cerrar',
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: _sheetCardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Secciones de venta rápida',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: VendoColors.primary,
                            foregroundColor: VendoColors.onPrimary,
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                          ),
                          onPressed: _createSection,
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Nueva sección'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (sections.isEmpty)
                      Text(
                        'Crea secciones personalizadas (ej. Medicina, Mesa enfrente, Pirotecnia, Dulces) para agrupar tus productos.',
                        style: theme.textTheme.bodySmall,
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  for (var i = 0; i < sections.length; i++) ...[
                                    if (i > 0) const SizedBox(width: 8),
                                    InputChip(
                                      avatar: (sections[i]
                                                  .iconEmoji
                                                  ?.trim()
                                                  .isNotEmpty ??
                                              false)
                                          ? Text(sections[i].iconEmoji!.trim())
                                          : null,
                                      label: Text(
                                        sections[i].name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      backgroundColor: Colors.white,
                                      side: const BorderSide(
                                        color: Color(0xFFCBD5E1),
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      deleteIcon:
                                          const Icon(Icons.close, size: 16),
                                      onDeleted: () =>
                                          _deleteSection(sections[i]),
                                      deleteButtonTooltipMessage:
                                          'Eliminar sección',
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _AllSectionsButton(
                            tooltip: 'Ver todas las secciones',
                            onPressed: () => _showAllManagerSections(sections),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: _sheetCardShadow,
                ),
                child: TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: 'Buscar producto por nombre o SKU',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            tooltip: 'Limpiar búsqueda',
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {
                                _query = '';
                                _resetPagination();
                              });
                            },
                          )
                        : null,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                  ),
                  onChanged: (v) => setState(() {
                    _query = v.trim().toLowerCase();
                    _resetPagination();
                  }),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _ManagerFilterChip(
                      label: 'Todos',
                      selected: _filter == 'all',
                      onSelected: () => setState(() {
                        _filter = 'all';
                        _resetPagination();
                      }),
                    ),
                    const SizedBox(width: 8),
                    _ManagerFilterChip(
                      label: 'En venta rápida',
                      selected: _filter == 'configured',
                      onSelected: () => setState(() {
                        _filter = 'configured';
                        _resetPagination();
                      }),
                    ),
                    const SizedBox(width: 8),
                    _ManagerFilterChip(
                      label: 'Sin código',
                      selected: _filter == 'no_barcode',
                      onSelected: () => setState(() {
                        _filter = 'no_barcode';
                        _resetPagination();
                      }),
                    ),
                    const SizedBox(width: 8),
                    _ManagerFilterChip(
                      label: 'Favoritos',
                      selected: _filter == 'favorites',
                      onSelected: () => setState(() {
                        _filter = 'favorites';
                        _resetPagination();
                      }),
                    ),
                    for (final section in sections) ...[
                      const SizedBox(width: 8),
                      _ManagerFilterChip(
                        label: section.name,
                        emoji: section.iconEmoji,
                        selected: _filter == 'sec:${section.id}',
                        onSelected: () => setState(() {
                          _filter = 'sec:${section.id}';
                          _resetPagination();
                        }),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: _sheetCardShadow,
                  ),
                  child: Builder(
                    builder: (context) {
                      if (quickAsync.hasValue) {
                        _cachedItems = quickAsync.value;
                      }
                      if (quickAsync.hasError && _cachedItems == null) {
                        return Center(child: Text(quickAsync.error.toString()));
                      }
                      final rawItems = _cachedItems;
                      if (rawItems == null) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final hasMore = rawItems.length > _limit;
                      final visible =
                          hasMore ? rawItems.take(_limit).toList() : rawItems;
                      if (!hasMore) {
                        _lastRequestedLimit = _limit;
                      }

                      if (visible.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Text(
                              'No hay productos que coincidan.',
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        );
                      }

                      return ListView.separated(
                        controller: _scrollCtrl,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        itemCount: visible.length + (hasMore ? 1 : 0),
                        separatorBuilder: (_, __) => const Divider(
                          height: 1,
                          indent: 14,
                          endIndent: 14,
                        ),
                        itemBuilder: (context, index) {
                          if (hasMore && index == visible.length) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                ),
                              ),
                            );
                          }
                          final entry = visible[index];
                          final p = entry.product;
                          final currentSectionId =
                              validSectionIds.contains(entry.sectionId)
                                  ? entry.sectionId
                                  : null;
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.name,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${formatCentsMxn(p.salePriceCents)} · '
                                        '${entry.hasNoBarcode ? 'Sin código' : p.barcode}',
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          color: VendoColors.textSecondary,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(
                                            color: const Color(0xFFCBD5E1),
                                          ),
                                        ),
                                        child: DropdownButtonHideUnderline(
                                          child: DropdownButton<String?>(
                                            value: currentSectionId,
                                            isDense: true,
                                            icon: const Icon(
                                              Icons.keyboard_arrow_down,
                                              size: 18,
                                            ),
                                            style: theme.textTheme.labelMedium
                                                ?.copyWith(
                                              color: VendoColors.textPrimary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                            items: [
                                              const DropdownMenuItem<String?>(
                                                value: null,
                                                child: Text('Sin sección'),
                                              ),
                                              for (final sec in sections)
                                                DropdownMenuItem<String?>(
                                                  value: sec.id,
                                                  child: Text(sec.displayLabel),
                                                ),
                                            ],
                                            onChanged: session == null ||
                                                    store == null
                                                ? null
                                                : (nextSection) => ref
                                                    .read(
                                                        salesRepositoryProvider)
                                                    .setQuickSaleProductSection(
                                                      companyId:
                                                          session.company.id,
                                                      storeId: store.id,
                                                      productId: p.id,
                                                      sectionId: nextSection,
                                                    ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: entry.isFavorite
                                      ? 'Quitar de favoritos'
                                      : 'Agregar a favoritos',
                                  icon: Icon(
                                    entry.isFavorite
                                        ? Icons.star_rounded
                                        : Icons.star_border_rounded,
                                    color: entry.isFavorite
                                        ? const Color(0xFFF59E0B)
                                        : VendoColors.textSecondary,
                                  ),
                                  onPressed: session == null || store == null
                                      ? null
                                      : () => ref
                                          .read(salesRepositoryProvider)
                                          .toggleQuickSaleFavorite(
                                            companyId: session.company.id,
                                            storeId: store.id,
                                            userId: session.user.id,
                                            productId: p.id,
                                          ),
                                ),
                                Switch.adaptive(
                                  value: entry.isConfiguredForQuickSale,
                                  activeThumbColor: Colors.white,
                                  activeTrackColor: VendoColors.primary,
                                  onChanged: session == null || store == null
                                      ? null
                                      : (nextValue) => ref
                                          .read(salesRepositoryProvider)
                                          .setQuickSaleEnabled(
                                            companyId: session.company.id,
                                            storeId: store.id,
                                            productId: p.id,
                                            isQuickSale: nextValue,
                                          ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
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

class _ManagerFilterChip extends StatelessWidget {
  const _ManagerFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    this.emoji,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;
  final String? emoji;

  @override
  Widget build(BuildContext context) {
    final trimmedEmoji = emoji?.trim() ?? '';
    return ChoiceChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trimmedEmoji.isNotEmpty) ...[
            Text(trimmedEmoji, style: const TextStyle(fontSize: 15)),
            const SizedBox(width: 5),
          ],
          Text(label),
        ],
      ),
      selected: selected,
      showCheckmark: true,
      checkmarkColor: const Color(0xFF1E3A8A),
      selectedColor: const Color(0xFFDCEAFE),
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        color: selected ? const Color(0xFF1E3A8A) : VendoColors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide(
        color: selected ? const Color(0xFFBFD7FA) : const Color(0xFFD8E4F3),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onSelected: (_) => onSelected(),
    );
  }
}

class _AllSectionsCardsDialog extends StatelessWidget {
  const _AllSectionsCardsDialog({
    required this.title,
    required this.cards,
    this.emptyMessage = 'No hay secciones disponibles.',
  });

  final String title;
  final List<Widget> cards;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.sizeOf(context);
    final maxWidth = (size.width - 24).clamp(280.0, 960.0);
    final maxHeight = size.height * 0.82;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
      clipBehavior: Clip.antiAlias,
      backgroundColor: _sheetCanvasBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: VendoColors.textPrimary,
                      ),
                    ),
                  ),
                  Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    elevation: 1,
                    child: IconButton(
                      tooltip: 'Cerrar',
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (cards.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Text(
                    emptyMessage,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: VendoColors.textSecondary,
                    ),
                  ),
                )
              else
                Flexible(
                  child: LayoutBuilder(
                    builder: (_, constraints) {
                      final columns = constraints.maxWidth >= 250
                          ? (constraints.maxWidth / 140).floor().clamp(2, 8)
                          : 1;
                      return GridView.builder(
                        shrinkWrap: true,
                        itemCount: cards.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          mainAxisExtent: 132,
                        ),
                        itemBuilder: (_, index) => cards[index],
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmojiCatalogDialog extends StatefulWidget {
  const _EmojiCatalogDialog({required this.initialEmoji});

  final String initialEmoji;

  @override
  State<_EmojiCatalogDialog> createState() => _EmojiCatalogDialogState();
}

class _EmojiCatalogDialogState extends State<_EmojiCatalogDialog> {
  int _selectedCategory = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.sizeOf(context);
    final maxWidth = (size.width - 32).clamp(280.0, 520.0);
    final maxHeight = (size.height * 0.68).clamp(280.0, 460.0);
    final emojis = _quickEmojiCatalog[_selectedCategory].emojis;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SizedBox(
        width: maxWidth,
        height: maxHeight,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Elegir emoji',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _quickEmojiCatalog.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (_, index) {
                    final selected = index == _selectedCategory;
                    return ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      showCheckmark: false,
                      label: Text(_quickEmojiCatalog[index].category),
                      selected: selected,
                      onSelected: (_) =>
                          setState(() => _selectedCategory = index),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: GridView.builder(
                  itemCount: emojis.length,
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 56,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                    mainAxisExtent: 48,
                  ),
                  itemBuilder: (_, index) {
                    final emoji = emojis[index];
                    final isSelected = emoji == widget.initialEmoji;
                    return InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => Navigator.of(context).pop(emoji),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFFE0ECFF)
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: isSelected
                              ? Border.all(color: VendoColors.primary)
                              : null,
                        ),
                        child: Center(
                          child: Text(
                            emoji,
                            style: const TextStyle(fontSize: 23),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (widget.initialEmoji.isNotEmpty)
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(''),
                      child: const Text('Quitar ícono'),
                    ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cerrar'),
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

class _SectionGridCard extends StatelessWidget {
  const _SectionGridCard({
    required this.title,
    required this.productCount,
    required this.selected,
    required this.onTap,
    this.emoji,
    this.onDelete,
  });

  final String? emoji;
  final String title;
  final int productCount;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final trimmedEmoji = emoji?.trim() ?? '';
    final countText =
        productCount == 1 ? '1 producto' : '$productCount productos';

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? VendoColors.primary : const Color(0xFFD8E4F3),
              width: selected ? 1.8 : 1,
            ),
            boxShadow: _sheetCardShadow,
          ),
          child: Stack(
            children: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 12,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (trimmedEmoji.isNotEmpty)
                        Text(
                          trimmedEmoji,
                          style: const TextStyle(fontSize: 30, height: 1.1),
                        )
                      else
                        const Icon(
                          Icons.inventory_2_outlined,
                          size: 28,
                          color: VendoColors.primary,
                        ),
                      const SizedBox(height: 6),
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: VendoColors.textPrimary,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0ECFF),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          countText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: const Color(0xFF1E3A8A),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (onDelete != null)
                Positioned(
                  top: 2,
                  right: 2,
                  child: IconButton(
                    tooltip: 'Eliminar sección',
                    visualDensity: VisualDensity.compact,
                    iconSize: 16,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 28,
                      height: 28,
                    ),
                    color: VendoColors.textSecondary,
                    icon: const Icon(Icons.close),
                    onPressed: onDelete,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
