import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:vendo/features/auth/presentation/auth_controller.dart';
import 'package:vendo/features/auth/presentation/invite_staff_screen.dart';
import 'package:vendo/features/products/domain/catalog_models.dart';
import 'package:vendo/features/products/presentation/catalog_controller.dart';
import 'package:vendo/features/sales/data/daily_summary_repository.dart';
import 'package:vendo/shared/widgets/quiero_section_header.dart';

final _dailyLines = StreamProvider.autoDispose
    .family<List<DailySaleLine>, DateTime>((ref, day) {
  final session = ref.watch(authControllerProvider).session;
  final store = session?.activeStore;
  if (session == null || store == null) return Stream.value(const []);
  return watchDailySaleLines(
    ref.watch(vendoDatabaseProvider),
    companyId: session.company.id,
    storeId: store.id,
    day: day,
  );
});

const _uncategorized = 'uncategorized';

class DailySummaryScreen extends ConsumerStatefulWidget {
  const DailySummaryScreen({super.key});

  @override
  ConsumerState<DailySummaryScreen> createState() => _DailySummaryScreenState();
}

class _DailySummaryScreenState extends ConsumerState<DailySummaryScreen> {
  DateTime _day = DateUtils.dateOnly(DateTime.now());
  MapEntry<String, String>? _category;
  MapEntry<String, String>? _product;

  void _moveDay(int offset) {
    setState(() => _day = DateTime(_day.year, _day.month, _day.day + offset));
  }

  Future<void> _pickDay(DateTime today) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2000),
      lastDate: today,
      locale: const Locale('es', 'MX'),
    );
    if (mounted && selected != null) setState(() => _day = selected);
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider).session;
    final today = DateUtils.dateOnly(DateTime.now());
    final provider = _dailyLines(_day);
    return Scaffold(
      appBar: quieroSectionHeader(
        context,
        actions: [
          if (session != null)
            PopupMenuButton<String>(
              tooltip: 'Cuenta',
              onSelected: (value) {
                final auth = ref.read(authControllerProvider.notifier);
                if (value == 'store') {
                  auth.clearActiveStore();
                } else if (value == 'password') {
                  context.push('/more/change-password');
                } else {
                  auth.logout();
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                    value: 'password', child: Text('Cambiar contraseña')),
                if (session.stores.length > 1)
                  const PopupMenuItem(
                      value: 'store', child: Text('Cambiar de tienda')),
                const PopupMenuItem(
                    value: 'logout', child: Text('Cerrar sesión')),
              ],
            ),
        ],
      ),
      backgroundColor: quieroSectionBackground,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _SummaryPair(children: [
            _Shortcut(
              label: 'Productos vendidos por periodo',
              icon: Icons.event_note_outlined,
              onTap: () => context.push('/more/sold-products'),
            ),
            if (session?.activeStore != null &&
                canInviteStaff(session?.company.role)) ...[
              _Shortcut(
                label: 'Invitar personal',
                icon: Icons.person_add_alt_1_outlined,
                onTap: () => context.push('/more/invite-staff'),
              ),
              _Shortcut(
                label: 'Equipo y accesos',
                icon: Icons.manage_accounts_outlined,
                onTap: () => context.push('/more/team-recovery'),
              ),
            ],
          ]),
          const SizedBox(height: 12),
          Text('Resumen diario',
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w800)),
          if (session?.activeStore != null) Text(session!.activeStore!.name),
          const SizedBox(height: 12),
          _SummarySurface(
              child: Row(
            children: [
              IconButton(
                tooltip: 'Día anterior',
                icon: const Icon(Icons.chevron_left),
                onPressed:
                    _day.isAfter(DateTime(2000)) ? () => _moveDay(-1) : null,
              ),
              Expanded(
                child: TextButton.icon(
                  onPressed: () => _pickDay(today),
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(DateFormat('dd/MM/yyyy').format(_day)),
                ),
              ),
              IconButton(
                tooltip: 'Día siguiente',
                icon: const Icon(Icons.chevron_right),
                onPressed: _day.isBefore(today) ? () => _moveDay(1) : null,
              ),
            ],
          )),
          if (_day != today)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => setState(() => _day = today),
                child: const Text('Hoy'),
              ),
            ),
          const SizedBox(height: 14),
          ...ref.watch(provider).when<List<Widget>>(
                skipLoadingOnRefresh: false,
                loading: () => [const LinearProgressIndicator()],
                error: (error, stack) => [
                  TextButton(
                    onPressed: () => ref.invalidate(provider),
                    child: const Text('Reintentar la carga del resumen'),
                  ),
                ],
                data: _buildReport,
              ),
        ],
      ),
    );
  }

  List<Widget> _buildReport(List<DailySaleLine> lines) {
    final categories = <String, String>{
      if (_category != null) _category!.key: _category!.value,
      for (final line in lines)
        line.categoryId ?? _uncategorized: line.categoryName ??
            (line.categoryId == null
                ? 'Sin categoría'
                : 'Categoría no disponible'),
    };
    final categoryLines = lines.where((line) =>
        _category == null ||
        (line.categoryId ?? _uncategorized) == _category!.key);
    final products = <String, String>{
      if (_product != null) _product!.key: _product!.value,
      for (final line in categoryLines)
        line.item.productId: line.item.productNameSnapshot,
    };
    final filtered = categoryLines
        .where(
            (line) => _product == null || line.item.productId == _product!.key)
        .toList();
    final totals = DailyTotals(filtered);
    final top = totals.products.values.toList()
      ..sort((a, b) => b.incomeCents.compareTo(a.incomeCents));
    final grossProfit = totals.pricedLines == 0 && totals.missingCostLines > 0
        ? 'Sin datos de costo'
        : formatCentsMxn(totals.grossProfitCents);
    final margin = totals.incomeWithCostCents > 0
        ? '${(100 * totals.grossProfitCents / totals.incomeWithCostCents).toStringAsFixed(1)} %'
        : '—';

    return [
      _SummaryFilter(
        label: 'Categoría',
        allLabel: 'Todas las categorías',
        options: categories,
        selected: _category,
        onChanged: (value) => setState(() {
          _category = value;
          _product = null;
        }),
      ),
      const SizedBox(height: 12),
      _SummaryFilter(
        label: 'Producto',
        allLabel: 'Todos los productos',
        options: products,
        selected: _product,
        onChanged: (value) => setState(() => _product = value),
      ),
      const SizedBox(height: 16),
      if (filtered.isEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(lines.isEmpty
              ? 'No hay ventas registradas en este día.'
              : 'No hay ventas que coincidan con los filtros.'),
        ),
      _SummaryPair(children: [
        _Kpi(Icons.storage_outlined, 'Ingreso total',
            formatCentsMxn(totals.incomeCents)),
        _Kpi(
            Icons.bar_chart_rounded,
            totals.missingCostLines > 0
                ? 'Ganancia bruta parcial'
                : 'Ganancia bruta',
            grossProfit),
      ]),
      const SizedBox(height: 8),
      _SummaryPair(children: [
        _Kpi(Icons.percent, 'Margen bruto', margin),
        _Kpi(Icons.shopping_cart_outlined, 'Ventas completadas',
            '${totals.saleCount}'),
      ]),
      if (totals.missingCostLines > 0)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child:
              Text('${totals.missingCostLines} partidas sin costo registrado. '
                  'La ganancia y el margen usan solo las partidas con costo.'),
        ),
      const SizedBox(height: 12),
      _SummarySurface(
        child: Column(
          children: [
            _metric(
                'Costo registrado',
                totals.pricedLines == 0 && totals.missingCostLines > 0
                    ? '—'
                    : formatCentsMxn(totals.costCents),
                leading: const Icon(Icons.layers_outlined)),
            const Divider(height: 1, indent: 12, endIndent: 12),
            _metric('Ingreso promedio por venta',
                formatCentsMxn(totals.averageCents),
                leading: const Icon(Icons.show_chart)),
            const Divider(height: 1, indent: 12, endIndent: 12),
            _metric('Ventas canceladas', '${totals.cancelledCount}',
                leading: const Icon(Icons.cancel_outlined)),
            const Divider(height: 1, indent: 12, endIndent: 12),
            _metric('Importe cancelado', formatCentsMxn(totals.cancelledCents),
                leading: const Icon(Icons.money_off_outlined)),
          ],
        ),
      ),
      if (top.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text('Top productos por ingreso',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        _SummarySurface(
          child: Column(
            children: [
              for (final (index, product) in top.take(5).indexed) ...[
                if (index > 0)
                  const Divider(height: 1, indent: 12, endIndent: 12),
                _metric(product.name, formatCentsMxn(product.incomeCents),
                    leading: _SummaryBadge(
                        child: Text('${index + 1}',
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)))),
              ],
            ],
          ),
        ),
      ],
      const SizedBox(height: 12),
      _SummarySurface(
        tinted: true,
        child: ListTile(
          dense: true,
          leading: Icon(Icons.info_outline,
              color: Theme.of(context).colorScheme.primary),
          title: Text(
            'Datos de este dispositivo. Las ventas se agrupan por la fecha en que se registraron. '
            'El filtro usa la categoría actual del producto.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ),
    ];
  }

  Widget _metric(String label, String value, {required Widget leading}) =>
      ListTile(
        dense: true,
        leading: leading,
        title: Text(label),
        trailing:
            Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      );
}

class _SummaryPair extends StatelessWidget {
  const _SummaryPair({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          const gap = 8.0;
          final twoColumns = children.length >= 2 &&
              constraints.maxWidth >= 300 &&
              MediaQuery.textScalerOf(context).scale(14) <= 18;
          final width = twoColumns
              ? (constraints.maxWidth - gap) / 2
              : constraints.maxWidth;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final child in children)
                SizedBox(width: width, child: child),
            ],
          );
        },
      );
}

class _SummarySurface extends StatelessWidget {
  const _SummarySurface({required this.child, this.tinted = false});

  final Widget child;
  final bool tinted;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: tinted ? colors.primary.withValues(alpha: 0.07) : colors.surface,
      borderRadius: BorderRadius.circular(14),
      elevation: tinted ? 0 : 1,
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _SummaryBadge extends StatelessWidget {
  const _SummaryBadge({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Padding(
        padding: const EdgeInsets.all(7),
        child: IconTheme.merge(
          data: IconThemeData(color: primary, size: 22),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: primary),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut(
      {required this.label, required this.icon, required this.onTap});

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _SummarySurface(
        tinted: true,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 66),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  Icon(icon, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(label,
                          style: const TextStyle(fontWeight: FontWeight.w700))),
                  const Icon(Icons.chevron_right, size: 18),
                ],
              ),
            ),
          ),
        ),
      );
}

class _Kpi extends StatelessWidget {
  const _Kpi(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => _SummarySurface(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 76),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                _SummaryBadge(child: Icon(icon)),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: Theme.of(context).textTheme.bodySmall),
                      Text(value,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _SummaryFilter extends StatelessWidget {
  const _SummaryFilter({
    required this.label,
    required this.allLabel,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final String label;
  final String allLabel;
  final Map<String, String> options;
  final MapEntry<String, String>? selected;
  final ValueChanged<MapEntry<String, String>?> onChanged;

  @override
  Widget build(BuildContext context) {
    final entries = options.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    return InputDecorator(
      decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Theme.of(context).colorScheme.surface,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: selected?.key ?? '',
          items: [
            DropdownMenuItem(value: '', child: Text(allLabel)),
            for (final entry in entries)
              DropdownMenuItem(
                  value: entry.key,
                  child: Text(entry.value, overflow: TextOverflow.ellipsis)),
          ],
          onChanged: (value) => onChanged(value == null || value.isEmpty
              ? null
              : MapEntry(value, options[value]!)),
        ),
      ),
    );
  }
}
