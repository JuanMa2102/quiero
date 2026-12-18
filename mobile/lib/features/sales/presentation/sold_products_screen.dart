import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:vendo/features/auth/presentation/auth_controller.dart';
import 'package:vendo/features/products/domain/catalog_models.dart';
import 'package:vendo/features/products/presentation/catalog_controller.dart';
import 'package:vendo/features/sales/data/daily_summary_repository.dart';
import 'package:vendo/shared/widgets/quiero_section_header.dart';

final _soldProductsProvider = StreamProvider.autoDispose
    .family<List<SoldProductTotals>, (DateTime, DateTime)>((ref, dates) {
  final session = ref.watch(authControllerProvider).session;
  final store = session?.activeStore;
  if (session == null || store == null) return Stream.value(const []);
  return watchSaleLinesByDateRange(
    ref.watch(vendoDatabaseProvider),
    companyId: session.company.id,
    storeId: store.id,
    firstDay: dates.$1,
    lastDay: dates.$2,
  ).map(summarizeSoldProducts);
});

class SoldProductsScreen extends ConsumerStatefulWidget {
  const SoldProductsScreen({super.key});

  @override
  ConsumerState<SoldProductsScreen> createState() => _SoldProductsScreenState();
}

class _SoldProductsScreenState extends ConsumerState<SoldProductsScreen> {
  static const _uncategorized = 'uncategorized';
  final _search = TextEditingController();
  String _query = '';
  MapEntry<String, String>? _category;
  late DateTimeRange _range;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _normalize(String value) => value
      .toLowerCase()
      .trim()
      .replaceAll(RegExp('[áàä]'), 'a')
      .replaceAll(RegExp('[éèë]'), 'e')
      .replaceAll(RegExp('[íìï]'), 'i')
      .replaceAll(RegExp('[óòö]'), 'o')
      .replaceAll(RegExp('[úùü]'), 'u');

  @override
  void initState() {
    super.initState();
    final today = DateUtils.dateOnly(DateTime.now());
    _range = DateTimeRange(
      start: DateTime(today.year, today.month, today.day - 6),
      end: today,
    );
  }

  Future<void> _chooseRange() async {
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: _range,
      firstDate: DateTime(2000),
      lastDate: DateUtils.dateOnly(DateTime.now()),
    );
    if (mounted && picked != null) setState(() => _range = picked);
  }

  @override
  Widget build(BuildContext context) {
    final provider = _soldProductsProvider((_range.start, _range.end));
    final date = DateFormat('dd/MM/yyyy');
    final store = ref.watch(authControllerProvider).session?.activeStore;
    final report = ref.watch(provider);
    final categories = <String, String>{
      if (_category != null) _category!.key: _category!.value,
      for (final product in report.valueOrNull ?? const <SoldProductTotals>[])
        (product.categoryId ?? _uncategorized): product.categoryName ??
            (product.categoryId == null
                ? 'Sin categoría'
                : 'Categoría no disponible'),
    };
    final categoryId = _category?.key;
    final categoryOptions = categories.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));

    return Scaffold(
      backgroundColor: quieroSectionBackground,
      appBar: AppBar(
        backgroundColor: quieroSectionBackground,
        shape: const Border(),
        title: const Text('Productos vendidos',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Text(store == null
                  ? 'Ventas de este dispositivo'
                  : '${store.name} · Ventas de este dispositivo'),
            ),
          ),
          SliverToBoxAdapter(
            child: _ReportCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextButton.icon(
                    onPressed: _chooseRange,
                    style: TextButton.styleFrom(
                      backgroundColor: const Color(0xFFE3EEFC),
                      foregroundColor: Theme.of(context).colorScheme.onSurface,
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(
                      '${date.format(_range.start)} – ${date.format(_range.end)}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _search,
                    onChanged: (value) =>
                        setState(() => _query = _normalize(value)),
                    decoration: InputDecoration(
                      hintText: 'Buscar por nombre de producto',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Limpiar búsqueda',
                              icon: const Icon(Icons.clear),
                              onPressed: () => setState(() {
                                _search.clear();
                                _query = '';
                              }),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Categoría',
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      prefixIcon: Icon(Icons.sell_outlined),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String?>(
                        isExpanded: true,
                        isDense: true,
                        value: categoryId,
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Todas las categorías'),
                          ),
                          for (final option in categoryOptions)
                            DropdownMenuItem<String?>(
                              value: option.key,
                              child: Text(option.value,
                                  overflow: TextOverflow.ellipsis),
                            ),
                        ],
                        onChanged: (value) => setState(() => _category =
                            value == null
                                ? null
                                : MapEntry(value, categories[value]!)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          report.when<Widget>(
            loading: () => const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, stack) => SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: TextButton(
                  onPressed: () => ref.invalidate(provider),
                  child: const Text('Reintentar la carga del desglose'),
                ),
              ),
            ),
            data: (allProducts) {
              final products = allProducts.where((product) {
                return (categoryId == null ||
                        (product.categoryId ?? _uncategorized) == categoryId) &&
                    _normalize(product.name).contains(_query);
              }).toList();
              if (products.isEmpty) {
                return SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                      child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                        allProducts.isEmpty
                            ? 'No hay productos vendidos en esas fechas.'
                            : 'No hay productos que coincidan con los filtros.',
                        textAlign: TextAlign.center),
                  )),
                );
              }
              final income =
                  products.fold<int>(0, (sum, p) => sum + p.incomeCents);
              return SliverList.builder(
                itemCount: products.length + 2,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return _IncomeBanner(
                      label: categoryId == null && _query.isEmpty
                          ? 'Ingreso del periodo'
                          : 'Ingreso de los resultados',
                      amount: formatCentsMxn(income),
                    );
                  }
                  if (index > products.length) {
                    return const SizedBox(height: 12);
                  }
                  return _ProductBreakdown(product: products[index - 1]);
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        color: Theme.of(context).colorScheme.surface,
        elevation: 2,
        child: Padding(padding: const EdgeInsets.all(12), child: child),
      );
}

class _IncomeBanner extends StatelessWidget {
  const _IncomeBanner({required this.label, required this.amount});

  final String label;
  final String amount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 2, 16, 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [Color(0xFFE5EEFC), Color(0xFFD2E4FC)],
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.storage_outlined,
                color: theme.colorScheme.onPrimary),
          ),
          Container(
            height: 38,
            width: 1,
            margin: const EdgeInsets.symmetric(horizontal: 12),
            color: theme.colorScheme.primary.withValues(alpha: 0.35),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.bodyMedium),
                Text(amount,
                    style: theme.textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductBreakdown extends StatelessWidget {
  const _ProductBreakdown({required this.product});

  final SoldProductTotals product;

  @override
  Widget build(BuildContext context) {
    final quantity = formatScaledQuantity(
      product.quantity,
      product.quantityScale,
      product.unit,
    );
    final theme = Theme.of(context);
    final hasCost = product.linesWithCost > 0;
    final metrics = [
      _ProductMetric(Icons.inventory_2_outlined, 'Vendido', quantity),
      _ProductMetric(
          Icons.attach_money, 'Ingreso', formatCentsMxn(product.incomeCents)),
      _ProductMetric(
        Icons.trending_up,
        hasCost && product.linesWithoutCost > 0
            ? 'Ganancia bruta parcial'
            : 'Ganancia bruta',
        hasCost
            ? formatCentsMxn(product.grossProfitCents)
            : 'Sin costo registrado',
        highlighted: hasCost && product.grossProfitCents >= 0,
      ),
    ];
    return _ReportCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(product.name,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800)),
          Text(product.sku, style: theme.textTheme.bodySmall),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 6.0;
              final columns = constraints.maxWidth >= 282 &&
                      MediaQuery.textScalerOf(context).scale(12) <= 14
                  ? 3
                  : 1;
              final width =
                  (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final metric in metrics)
                    SizedBox(width: width, child: metric),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ProductMetric extends StatelessWidget {
  const _ProductMetric(this.icon, this.label, this.value,
      {this.highlighted = false});

  final IconData icon;
  final String label;
  final String value;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 54),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: highlighted ? const Color(0xFFEAF6E6) : const Color(0xFFE9F2FD),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon,
              size: 16,
              color: highlighted
                  ? const Color(0xFF176445)
                  : theme.colorScheme.primary),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.labelSmall),
                Text(value,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
