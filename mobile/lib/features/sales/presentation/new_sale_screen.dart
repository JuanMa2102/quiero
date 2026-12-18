import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vendo/app/theme/vendo_tokens.dart';
import 'package:vendo/features/auth/presentation/auth_controller.dart';
import 'package:vendo/features/products/domain/catalog_models.dart';
import 'package:vendo/features/products/presentation/catalog_controller.dart';
import 'package:vendo/features/products/presentation/sync_status_screen.dart';
import 'package:vendo/features/sales/domain/sale_models.dart';
import 'package:vendo/features/sales/presentation/quick_sale_sheets.dart';
import 'package:vendo/features/sales/presentation/sales_controller.dart';
import 'package:vendo/shared/widgets/quiero_section_header.dart';

const _saleBackground = Color(0xFFEDF4FC);
const _saleCard = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(20)),
  boxShadow: [
    BoxShadow(color: Color(0x142B4E78), blurRadius: 18, offset: Offset(0, 7)),
  ],
);

class NewSaleScreen extends ConsumerStatefulWidget {
  const NewSaleScreen({super.key});

  @override
  ConsumerState<NewSaleScreen> createState() => _NewSaleScreenState();
}

class _NewSaleScreenState extends ConsumerState<NewSaleScreen> {
  final _searchCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _paidCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    _notesCtrl.dispose();
    _paidCtrl.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchCtrl.clear();
    ref.read(salesSearchQueryProvider.notifier).state = '';
    ref.read(salesSearchLimitProvider.notifier).state = 40;
  }

  Future<void> _submitLookupCode(String rawCode) async {
    final code = rawCode.trim();
    if (code.isEmpty) return;

    final session = ref.read(authControllerProvider).session;
    final store = session?.activeStore;
    if (session == null || store == null) return;

    final found = await ref.read(catalogRepositoryProvider).findByBarcodeOrSku(
          companyId: session.company.id,
          storeId: store.id,
          code: code,
          includeInactive: false,
        );
    if (!mounted) return;

    if (found != null) {
      final added =
          ref.read(salesCartControllerProvider.notifier).addProduct(found);
      if (added) {
        _clearSearch();
      }
      return;
    }

    final inactive =
        await ref.read(catalogRepositoryProvider).findByBarcodeOrSku(
              companyId: session.company.id,
              storeId: store.id,
              code: code,
              includeInactive: true,
            );
    if (!mounted) return;

    if (inactive != null && !inactive.isActive) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('El producto "${inactive.name}" está desactivado.'),
        ),
      );
      return;
    }

    final results =
        ref.read(salesSearchResultsProvider).valueOrNull ?? const [];
    if (results.length == 1) {
      final added = ref
          .read(salesCartControllerProvider.notifier)
          .addProduct(results.first);
      if (added) {
        _clearSearch();
      }
      return;
    }

    await _promptUnknownCode(code);
  }

  Future<void> _toggleFavoriteProduct(ProductEntity product) async {
    final session = ref.read(authControllerProvider).session;
    final store = session?.activeStore;
    if (session == null || store == null) return;
    final isFav =
        await ref.read(salesRepositoryProvider).toggleQuickSaleFavorite(
              companyId: session.company.id,
              storeId: store.id,
              userId: session.user.id,
              productId: product.id,
            );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(
            isFav
                ? '"${product.name}" agregado a Favoritos.'
                : '"${product.name}" quitado de Favoritos.',
          ),
        ),
      );
  }

  Future<void> _openQuickSalePopup() async {
    await showQuickSalePickerSheet(
      context,
      onTapProduct: _quickAddProduct,
      onToggleFavorite: _toggleFavoriteProduct,
    );
  }

  Future<void> _quickAddProduct(ProductEntity product) async {
    final added =
        ref.read(salesCartControllerProvider.notifier).addProduct(product);
    if (!added) return;
    HapticFeedback.selectionClick().then<void>((_) {}, onError: (_) {});
  }

  Future<void> _scanAndAddProduct() async {
    await context.push<void>('/scanner?mode=sale');
  }

  Future<void> _promptUnknownCode(String code) async {
    final shouldRegister = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Código no encontrado'),
        content: Text(
          'El código "$code" no está en el catálogo de esta tienda. '
          'Puedes registrarlo ahora sin perder los artículos del carrito.',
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
        Uri(path: '/sales/new-product', queryParameters: {'barcode': code})
            .toString(),
      );
    }
  }

  Future<void> _editItemQuantityDialog(CartItem item) async {
    final initialText = item.quantityScale > 1
        ? (item.quantity / item.quantityScale).toStringAsFixed(3)
        : item.quantity.toString();
    final qtyCtrl = TextEditingController(text: initialText);
    String? localError;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(item.productName),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Disponible: ${formatScaledQuantity(item.availableStockQty, item.quantityScale, item.unit)}',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: VendoSpacing.md),
              TextField(
                controller: qtyCtrl,
                autofocus: true,
                keyboardType: TextInputType.numberWithOptions(
                  decimal: item.quantityScale > 1,
                ),
                decoration: InputDecoration(
                  labelText: 'Cantidad (${item.unit})',
                  errorText: localError,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () {
                final parsed = parseScaledQuantity(
                  qtyCtrl.text,
                  item.quantityScale,
                );
                if (parsed == null || parsed <= 0) {
                  setDialogState(() {
                    localError = 'Ingresa una cantidad mayor a cero.';
                  });
                  return;
                }
                if (parsed > item.availableStockQty) {
                  setDialogState(() {
                    localError = 'Supera las existencias disponibles.';
                  });
                  return;
                }
                ref
                    .read(salesCartControllerProvider.notifier)
                    .setItemQuantity(item.productId, parsed);
                Navigator.of(ctx).pop();
              },
              child: const Text('Aplicar'),
            ),
          ],
        ),
      ),
    );
    qtyCtrl.dispose();
  }

  Future<void> _confirmSale() async {
    final receipt =
        await ref.read(salesCartControllerProvider.notifier).confirmSale();
    if (receipt == null || !mounted) return;

    _notesCtrl.clear();
    _paidCtrl.clear();
    _clearSearch();

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.check_circle_outline,
          color: VendoColors.success,
          size: 48,
        ),
        title: const Text('Venta registrada'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Folio: ${receipt.sale.folio}',
              style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if ((receipt.sale.createdByUserName ?? '').trim().isNotEmpty) ...[
              const SizedBox(height: VendoSpacing.xs),
              Text(
                'Vendió: ${receipt.sale.createdByUserName}',
                style: Theme.of(ctx).textTheme.bodyMedium,
              ),
            ],
            const SizedBox(height: VendoSpacing.xs),
            Text(
              'Pago: ${formatPaymentMethodLabel(receipt.sale.paymentMethod)}',
              style: Theme.of(ctx).textTheme.bodyMedium,
            ),
            const SizedBox(height: VendoSpacing.xs),
            Text(
              'Total: ${formatCentsMxn(receipt.sale.totalCents)}',
              style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (receipt.amountPaidCents != null) ...[
              const SizedBox(height: VendoSpacing.xs),
              Text(
                'Pagó con: ${formatCentsMxn(receipt.amountPaidCents!)}',
                style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                'Cambio: ${formatCentsMxn(receipt.changeCents ?? 0)}',
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                  color: VendoColors.success,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
            const SizedBox(height: VendoSpacing.xs),
            Text(
              'Artículos: ${receipt.itemCount}',
              style: Theme.of(ctx).textTheme.bodyMedium,
            ),
            if (receipt.sale.notes != null) ...[
              const SizedBox(height: VendoSpacing.xs),
              Text(
                'Nota: ${receipt.sale.notes}',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: VendoSpacing.md),
            Text(
              'La venta se guardó en el teléfono y quedó lista para sincronizar.',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Nueva venta'),
          ),
        ],
      ),
    );
  }

  Future<void> _showSaleNote() {
    FocusScope.of(context).unfocus();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => Consumer(
        builder: (context, ref, _) {
          final controller = ref.read(salesCartControllerProvider.notifier);
          return SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                16,
                0,
                16,
                16 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Nota de venta',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _notesCtrl,
                    onChanged: controller.setNotes,
                    decoration:
                        const InputDecoration(labelText: 'Nota opcional'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: const Text('Listo'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider).session;
    final activeStore = session?.activeStore;
    final cart = ref.watch(salesCartControllerProvider);
    final searchQuery = ref.watch(salesSearchQueryProvider);
    final searchResultsAsync = ref.watch(salesSearchResultsProvider);

    return Scaffold(
      backgroundColor: _saleBackground,
      appBar: quieroSectionHeader(
        context,
        title: 'Nueva venta',
        storeLabel: (activeStore == null
            ? null
            : '${session!.company.name} · ${activeStore.name}'),
        actions: [
          const SyncStatusButton(),
        ],
      ),
      body: Column(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  VendoSpacing.lg,
                  VendoSpacing.md,
                  VendoSpacing.lg,
                  VendoSpacing.sm,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        textInputAction: TextInputAction.search,
                        onChanged: (value) {
                          ref.read(salesSearchLimitProvider.notifier).state =
                              40;
                          ref.read(salesSearchQueryProvider.notifier).state =
                              value;
                        },
                        onSubmitted: _submitLookupCode,
                        decoration: InputDecoration(
                          hintText: 'Nombre, SKU o código',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: searchQuery.isNotEmpty
                              ? IconButton(
                                  tooltip: 'Limpiar búsqueda',
                                  icon: const Icon(Icons.clear),
                                  onPressed: _clearSearch,
                                )
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: VendoSpacing.xs),
                    IconButton.filled(
                      tooltip: 'Escanear',
                      style: IconButton.styleFrom(
                        backgroundColor: VendoColors.primary,
                        foregroundColor: VendoColors.onPrimary,
                        minimumSize: const Size(
                          VendoSpacing.minTouchTarget,
                          VendoSpacing.minTouchTarget,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(VendoSpacing.radius),
                        ),
                      ),
                      onPressed: _scanAndAddProduct,
                      icon: const Icon(Icons.qr_code_scanner),
                    ),
                    const SizedBox(width: VendoSpacing.xs),
                    IconButton.filledTonal(
                      tooltip: 'Venta rápida',
                      style: IconButton.styleFrom(
                        minimumSize: const Size(
                          VendoSpacing.minTouchTarget,
                          VendoSpacing.minTouchTarget,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(VendoSpacing.radius),
                        ),
                      ),
                      onPressed: _openQuickSalePopup,
                      icon: const Icon(Icons.flash_on_outlined),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Column(children: [
                    if (searchQuery.trim().isNotEmpty)
                      _SearchSuggestionsPanel(
                        resultsAsync: searchResultsAsync,
                        limit: ref.watch(salesSearchLimitProvider),
                        onLoadMore: () => ref
                            .read(salesSearchLimitProvider.notifier)
                            .state += 40,
                        onSelectProduct: (product) {
                          final added = ref
                              .read(salesCartControllerProvider.notifier)
                              .addProduct(product);
                          if (added) {
                            _clearSearch();
                          }
                        },
                      ),
                    if (cart.errorMessage != null)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.symmetric(
                          horizontal: VendoSpacing.lg,
                          vertical: VendoSpacing.xs,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: VendoSpacing.md,
                          vertical: VendoSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: VendoColors.error.withValues(alpha: 0.08),
                          border: Border.all(color: VendoColors.error),
                          borderRadius:
                              BorderRadius.circular(VendoSpacing.radius),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline,
                              color: VendoColors.error,
                              size: 20,
                            ),
                            const SizedBox(width: VendoSpacing.sm),
                            Expanded(
                              child: Text(
                                cart.errorMessage!,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: VendoColors.error),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Cerrar aviso',
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.close, size: 18),
                              color: VendoColors.error,
                              onPressed: () => ref
                                  .read(salesCartControllerProvider.notifier)
                                  .clearError(),
                            ),
                          ],
                        ),
                      ),
                  ]),
                ),
                if (cart.isEmpty)
                  SliverToBoxAdapter(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(VendoSpacing.xl),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.shopping_cart_outlined,
                              size: 48,
                              color: VendoColors.textSecondary,
                            ),
                            const SizedBox(height: VendoSpacing.md),
                            Text(
                              'Carrito vacío',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: VendoSpacing.xs),
                            Text(
                              'Escanea un código, busca por nombre o usa Venta rápida para productos sin código.',
                              style: Theme.of(context).textTheme.bodySmall,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final item = cart.items[index];
                          return _CartItemTile(
                            item: item,
                            onDecrement: () => ref
                                .read(salesCartControllerProvider.notifier)
                                .decrementItem(item.productId),
                            onIncrement: () => ref
                                .read(salesCartControllerProvider.notifier)
                                .incrementItem(item.productId),
                            onTapQuantity: () => _editItemQuantityDialog(item),
                            onRemove: () => ref
                                .read(salesCartControllerProvider.notifier)
                                .removeItem(item.productId),
                          );
                        },
                        childCount: cart.items.length,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              decoration: _saleCard,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Icon(
                        cart.isCardPayment
                            ? Icons.credit_card
                            : Icons.payments_outlined,
                        size: 18,
                        color: cart.isCardPayment
                            ? VendoColors.primary
                            : VendoColors.textSecondary,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Venta con tarjeta',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Switch.adaptive(
                        value: cart.isCardPayment,
                        onChanged: cart.isSubmitting
                            ? null
                            : (isCard) {
                                if (isCard) _paidCtrl.clear();
                                ref
                                    .read(salesCartControllerProvider.notifier)
                                    .setPaymentMethod(isCard ? 'card' : 'cash');
                              },
                      ),
                    ],
                  ),
                  if (!cart.isCardPayment) ...[
                    TextField(
                      controller: _paidCtrl,
                      enabled: !cart.isSubmitting,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: ref
                          .read(salesCartControllerProvider.notifier)
                          .setPaidInput,
                      decoration: const InputDecoration(
                        labelText: 'Pago con (MXN, opcional)',
                        prefixText: r'$ ',
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: VendoSpacing.xs),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Total',
                                style: Theme.of(context).textTheme.bodySmall),
                            Text(formatCentsMxn(cart.totalCents),
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                )),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Nota de venta',
                        onPressed: cart.isSubmitting ? null : _showSaleNote,
                        icon: Badge(
                          isLabelVisible: _notesCtrl.text.trim().isNotEmpty,
                          child: const Icon(Icons.edit_note),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: FilledButton(
                          onPressed: (cart.isEmpty || cart.isSubmitting)
                              ? null
                              : _confirmSale,
                          child: cart.isSubmitting
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: VendoColors.onPrimary,
                                  ),
                                )
                              : const Text('Confirmar venta',
                                  textAlign: TextAlign.center),
                        ),
                      ),
                    ],
                  ),
                  if (!cart.isCardPayment && _paidCtrl.text.isNotEmpty)
                    _ChangeReadout(cart: cart),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChangeReadout extends StatelessWidget {
  const _ChangeReadout({required this.cart});

  final CartState cart;

  @override
  Widget build(BuildContext context) {
    final String label;
    final String value;
    final Color color;

    if (cart.hasInvalidPaidInput) {
      label = 'Pago';
      value = 'Inválido';
      color = VendoColors.error;
    } else if (cart.changeCents == null) {
      label = 'Cambio';
      value = '—';
      color = VendoColors.textSecondary;
    } else if (cart.changeCents! >= 0) {
      label = 'Cambio';
      value = formatCentsMxn(cart.changeCents!);
      color = VendoColors.success;
    } else {
      label = 'Falta';
      value = formatCentsMxn(-cart.changeCents!);
      color = VendoColors.warning;
    }

    return Text(
      '$label · $value',
      textAlign: TextAlign.end,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: color,
        fontWeight: FontWeight.w700,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

class _SearchSuggestionsPanel extends StatelessWidget {
  const _SearchSuggestionsPanel({
    required this.resultsAsync,
    required this.limit,
    required this.onLoadMore,
    required this.onSelectProduct,
  });

  final AsyncValue<List<ProductEntity>> resultsAsync;
  final int limit;
  final VoidCallback onLoadMore;
  final ValueChanged<ProductEntity> onSelectProduct;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 210),
      margin: const EdgeInsets.fromLTRB(
        VendoSpacing.lg,
        0,
        VendoSpacing.lg,
        VendoSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: VendoColors.surface,
        border: Border.all(color: VendoColors.border),
        borderRadius: BorderRadius.circular(VendoSpacing.radius),
      ),
      child: resultsAsync.when(
        data: (rawProducts) {
          final hasMore = rawProducts.length > limit;
          final products =
              hasMore ? rawProducts.take(limit).toList() : rawProducts;
          if (products.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(VendoSpacing.md),
              child: Text(
                'Sin coincidencias en el catálogo de esta tienda.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            );
          }
          return NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (hasMore &&
                  notification.metrics.pixels >=
                      notification.metrics.maxScrollExtent - 120) {
                onLoadMore();
              }
              return false;
            },
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: products.length + (hasMore ? 1 : 0),
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (context, index) {
                if (hasMore && index == products.length) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Center(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  );
                }
                final p = products[index];
                final outOfStock = p.stockQty <= 0;
                return ListTile(
                  dense: true,
                  minTileHeight: VendoSpacing.minTouchTarget,
                  enabled: !outOfStock,
                  title: Text(p.name),
                  subtitle: Text(
                    '${p.sku} · Disp: ${formatScaledQuantity(p.stockQty, p.quantityScale, p.unit)}',
                  ),
                  trailing: Text(
                    formatCentsMxn(p.salePriceCents),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  onTap: outOfStock ? null : () => onSelectProduct(p),
                );
              },
            ),
          );
        },
        loading: () => const Padding(
          padding: EdgeInsets.all(VendoSpacing.md),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (err, _) => Padding(
          padding: const EdgeInsets.all(VendoSpacing.md),
          child: Text(err.toString()),
        ),
      ),
    );
  }
}

class _CartItemTile extends StatelessWidget {
  const _CartItemTile({
    required this.item,
    required this.onDecrement,
    required this.onIncrement,
    required this.onTapQuantity,
    required this.onRemove,
  });

  final CartItem item;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onTapQuantity;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final qtyText = formatScaledQuantity(
      item.quantity,
      item.quantityScale,
      item.unit,
    );
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: _saleCard,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.productName,
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    Text(
                        '${formatCentsMxn(item.unitPriceCents)} / ${item.unit} · ${item.sku}',
                        style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(formatCentsMxn(item.subtotalCents),
                    textAlign: TextAlign.end,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    )),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              IconButton.outlined(
                tooltip: 'Disminuir cantidad',
                onPressed: onDecrement,
                icon: const Icon(Icons.remove),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: onTapQuantity,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDBEAFE),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(qtyText,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.outlined(
                tooltip: 'Aumentar cantidad',
                onPressed: onIncrement,
                icon: const Icon(Icons.add),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Quitar del carrito',
                onPressed: onRemove,
                icon: const Icon(Icons.delete_outline,
                    color: VendoColors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
