import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:vendo/features/auth/domain/auth_models.dart';
import 'package:vendo/features/auth/presentation/auth_controller.dart';
import 'package:vendo/features/products/domain/catalog_models.dart';
import 'package:vendo/features/products/presentation/catalog_controller.dart';
import 'package:vendo/features/products/presentation/sync_status_screen.dart';
import 'package:vendo/features/sales/data/sales_repository.dart';
import 'package:vendo/features/sales/domain/sale_models.dart';
import 'package:vendo/features/sales/presentation/sales_controller.dart';
import 'package:vendo/shared/widgets/quiero_section_header.dart';

final _historyProvider = StreamProvider.autoDispose<List<SaleEntity>>((ref) {
  final session = ref.watch(authControllerProvider).session;
  final store = session?.activeStore;
  if (session == null || store == null) return Stream.value(const []);
  return ref.watch(salesRepositoryProvider).watchSales(
        companyId: session.company.id,
        storeId: store.id,
        includeItems: true,
      );
});

final _detailProvider =
    FutureProvider.autoDispose.family<SaleEntity?, String>((ref, saleId) {
  final session = ref.watch(authControllerProvider).session;
  final store = session?.activeStore;
  if (session == null || store == null) return null;
  return ref.watch(salesRepositoryProvider).getSaleById(
        companyId: session.company.id,
        storeId: store.id,
        saleId: saleId,
      );
});

String _date(DateTime date) =>
    DateFormat('dd/MM/yyyy HH:mm').format(date.toLocal());

String _status(SaleEntity sale) =>
    sale.status == 'cancelled' ? 'Cancelada' : 'Completada';

String? _cashierLabel(SaleEntity sale, AuthSession? session) {
  final syncedName = sale.createdByUserName?.trim();
  if (syncedName != null && syncedName.isNotEmpty) return syncedName;
  if (session != null && session.user.id == sale.createdByUserId) {
    final fullName = session.user.fullName.trim();
    return fullName.isNotEmpty ? fullName : session.user.username;
  }
  return null;
}

class SalesHistoryScreen extends ConsumerStatefulWidget {
  const SalesHistoryScreen({super.key});

  @override
  ConsumerState<SalesHistoryScreen> createState() => _SalesHistoryScreenState();
}

class _SalesHistoryScreenState extends ConsumerState<SalesHistoryScreen> {
  String _folio = '';
  String _statusFilter = '';
  String _paymentFilter = '';
  DateTimeRange? _dates = _todayRange();

  static DateTimeRange _todayRange() {
    final today = DateUtils.dateOnly(DateTime.now());
    return DateTimeRange(start: today, end: today);
  }

  static DateTimeRange _recentDays() {
    final today = DateUtils.dateOnly(DateTime.now());
    return DateTimeRange(
      start: DateTime(today.year, today.month, today.day - 6),
      end: today,
    );
  }

  String _formatDateRangeLabel(DateTimeRange? dates, DateFormat dateFormat) {
    if (dates == null) return 'Todas las fechas';
    if (dates.start == dates.end) {
      final today = DateUtils.dateOnly(DateTime.now());
      final formatted = dateFormat.format(dates.start);
      return dates.start == today ? 'Hoy · $formatted' : formatted;
    }
    return '${dateFormat.format(dates.start)} – ${dateFormat.format(dates.end)}';
  }

  Future<void> _pickDates() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDateRange: _dates,
    );
    if (mounted && range != null) setState(() => _dates = range);
  }

  Future<void> _showMoreFilters() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (key, label, icon) in [
              ('today', 'Hoy', Icons.today_outlined),
              ('week', 'Últimos 7 días', Icons.date_range_outlined),
              ('all', 'Todas las fechas', Icons.calendar_month_outlined),
            ])
              ListTile(
                leading: Icon(icon),
                title: Text(label),
                onTap: () => Navigator.pop(context, key),
              ),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    setState(() => _dates = switch (choice) {
          'today' => _todayRange(),
          'week' => _recentDays(),
          _ => null,
        });
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider).session;
    final store = session?.activeStore;
    final report = ref.watch(_historyProvider);
    final dates = _dates;
    final allSales = report.valueOrNull ?? const <SaleEntity>[];
    final sales = allSales.where((sale) {
      final day = DateUtils.dateOnly(sale.createdAt.toLocal());
      final cashier = (_cashierLabel(sale, session) ?? '').toLowerCase();
      final matchesQuery = _folio.isEmpty ||
          sale.folio.toLowerCase().contains(_folio) ||
          cashier.contains(_folio);
      return matchesQuery &&
          (_statusFilter.isEmpty || sale.status == _statusFilter) &&
          (_paymentFilter.isEmpty || sale.paymentMethod == _paymentFilter) &&
          (dates == null ||
              (!day.isBefore(dates.start) && !day.isAfter(dates.end)));
    }).toList();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(20),
      borderSide: BorderSide(color: colors.outlineVariant),
    );
    final dateFormat = DateFormat('dd/MM/yyyy');

    return Scaffold(
      backgroundColor: quieroSectionBackground,
      appBar: quieroSectionHeader(
        context,
        title: 'Historial',
        storeLabel:
            store == null ? null : '${session!.company.name} · ${store.name}',
        actions: [
          const SyncStatusButton(),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref
              .read(catalogSyncControllerProvider.notifier)
              .syncActiveStore();
        },
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _HistorySummary(sales: sales),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colors.onSurface,
                        backgroundColor: colors.surface,
                        side: border.borderSide,
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: _pickDates,
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_outlined, size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                            child:
                                Text(_formatDateRangeLabel(dates, dateFormat)),
                          ),
                          const Icon(Icons.expand_more, size: 18),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'Buscar por folio o vendedor',
                        prefixIcon: const Icon(Icons.search, size: 20),
                        isDense: true,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 10),
                        filled: true,
                        fillColor: colors.surface,
                        border: border,
                        enabledBorder: border,
                      ),
                      onChanged: (value) =>
                          setState(() => _folio = value.trim().toLowerCase()),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: DecoratedBox(
                            decoration: ShapeDecoration(
                                color: colors.surface,
                                shape: StadiumBorder(side: border.borderSide)),
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _statusFilter,
                                  isExpanded: true,
                                  icon: const Icon(Icons.expand_more, size: 18),
                                  style: theme.textTheme.bodySmall,
                                  items: const [
                                    DropdownMenuItem(
                                        value: '',
                                        child: Text('Todos los estados',
                                            overflow: TextOverflow.ellipsis)),
                                    DropdownMenuItem(
                                        value: 'completed',
                                        child: Text('Completadas')),
                                    DropdownMenuItem(
                                        value: 'cancelled',
                                        child: Text('Canceladas')),
                                  ],
                                  onChanged: (value) => setState(
                                      () => _statusFilter = value ?? ''),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextButton.icon(
                            style: TextButton.styleFrom(
                              backgroundColor: const Color(0xFFE3ECFC),
                              minimumSize: const Size(0, 48),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              shape: const StadiumBorder(),
                            ),
                            onPressed: _showMoreFilters,
                            icon: const Icon(Icons.tune, size: 18),
                            label: const Text('Más filtros'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SegmentedButton<String>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment<String>(
                          value: '',
                          label: Text('Todos'),
                        ),
                        ButtonSegment<String>(
                          value: 'cash',
                          icon: Icon(Icons.payments_outlined, size: 16),
                          label: Text('Efectivo'),
                        ),
                        ButtonSegment<String>(
                          value: 'card',
                          icon: Icon(Icons.credit_card_outlined, size: 16),
                          label: Text('Tarjeta'),
                        ),
                      ],
                      selected: {_paymentFilter},
                      onSelectionChanged: (selection) {
                        if (selection.isEmpty) return;
                        setState(() => _paymentFilter = selection.first);
                      },
                    ),
                  ],
                ),
              ),
            ),
            report.when<Widget>(
              loading: () => const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator())),
              error: (error, stack) => SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                    child: TextButton(
                  onPressed: () => ref.invalidate(_historyProvider),
                  child: const Text('No se pudo cargar. Reintentar'),
                )),
              ),
              data: (_) => sales.isEmpty
                  ? SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Text(allSales.isEmpty
                            ? 'Todavía no hay ventas.'
                            : 'No hay ventas con esos filtros.'),
                      ))
                  : SliverPadding(
                      padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
                      sliver: SliverList.builder(
                        itemCount: sales.length,
                        itemBuilder: (context, index) => _HistorySaleCard(
                          sale: sales[index],
                          cashierLabel: _cashierLabel(sales[index], session),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistorySummary extends StatelessWidget {
  const _HistorySummary({required this.sales});

  final List<SaleEntity> sales;

  @override
  Widget build(BuildContext context) {
    var count = 0;
    var income = 0;
    var cashIncome = 0;
    var cardIncome = 0;
    var pieces = 0;
    var lines = 0;
    var onlyPieces = true;
    for (final sale in sales.where((sale) => sale.status == 'completed')) {
      count++;
      income += sale.totalCents;
      if (sale.paymentMethod == 'card') {
        cardIncome += sale.totalCents;
      } else {
        cashIncome += sale.totalCents;
      }
      for (final item in sale.items) {
        lines++;
        onlyPieces &= item.unitSnapshot == 'pieza' && item.quantityScale == 1;
        pieces += item.quantity;
      }
    }
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _HistoryMetric(
                'Ingreso efectivo',
                formatCentsMxn(cashIncome),
                Icons.payments_outlined,
                green: true,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _HistoryMetric(
                'Ingreso tarjeta',
                formatCentsMxn(cardIncome),
                Icons.credit_card_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _HistoryMetric(
                'Total',
                formatCentsMxn(income),
                Icons.attach_money,
                green: true,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _HistoryMetric(
                'Ventas',
                '$count',
                Icons.receipt_long_outlined,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _HistoryMetric(
                'Productos',
                onlyPieces ? '$pieces piezas' : '$lines partidas',
                Icons.shopping_bag_outlined,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HistoryMetric extends StatelessWidget {
  const _HistoryMetric(this.label, this.value, this.icon, {this.green = false});

  final String label;
  final String value;
  final IconData icon;
  final bool green;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color:
                    green ? const Color(0xFFDCFCE7) : const Color(0xFFE3ECFC),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon,
                  size: 17,
                  color: green
                      ? const Color(0xFF166534)
                      : theme.colorScheme.primary),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall,
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistorySaleCard extends StatelessWidget {
  const _HistorySaleCard({required this.sale, this.cashierLabel});
  final SaleEntity sale;
  final String? cashierLabel;

  @override
  Widget build(BuildContext context) {
    final cancelled = sale.status == 'cancelled';
    final color = cancelled ? const Color(0xFFB91C1C) : const Color(0xFF166534);
    final tint = cancelled ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7);
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
              color: tint, borderRadius: BorderRadius.circular(10)),
          child: Icon(
              cancelled ? Icons.cancel_outlined : Icons.check_circle_outline,
              color: color,
              size: 21),
        ),
        title: Text(sale.folio,
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w800)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_date(sale.createdAt), style: theme.textTheme.bodySmall),
            if (cashierLabel != null) ...[
              const SizedBox(height: 2),
              Row(
                children: [
                  Icon(
                    Icons.person_outline,
                    size: 14,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Vendió: $cashierLabel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 3),
            Wrap(
              spacing: 8,
              runSpacing: 3,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                      color: tint, borderRadius: BorderRadius.circular(12)),
                  child: Text(_status(sale),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w700,
                      )),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE3ECFC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        sale.paymentMethod == 'card'
                            ? Icons.credit_card_outlined
                            : Icons.payments_outlined,
                        size: 13,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        formatPaymentMethodLabel(sale.paymentMethod),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                if (sale.noteCount > 0)
                  Tooltip(
                    message: sale.noteCount == 1
                        ? '1 nota'
                        : '${sale.noteCount} notas',
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.sticky_note_2_outlined,
                            size: 15, color: theme.colorScheme.primary),
                        const SizedBox(width: 3),
                        Text(
                          sale.noteCount > 9 ? '+9' : '${sale.noteCount}',
                          style: theme.textTheme.labelSmall
                              ?.copyWith(color: theme.colorScheme.primary),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(formatCentsMxn(sale.totalCents),
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(width: 5),
          const Icon(Icons.chevron_right, size: 18),
        ]),
        onTap: () => context.push('/history/${sale.id}'),
      ),
    );
  }
}

class _DetailPanel extends StatelessWidget {
  const _DetailPanel({required this.child, this.color});

  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color ?? colors.surface,
        border: color == null ? Border.all(color: colors.outlineVariant) : null,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}

class _DetailIcon extends StatelessWidget {
  const _DetailIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFFE1ECFC),
          borderRadius: BorderRadius.circular(10),
        ),
        child:
            Icon(icon, color: Theme.of(context).colorScheme.primary, size: 22),
      );
}

class _SaleDetailHeader extends StatelessWidget {
  const _SaleDetailHeader({required this.sale, this.cashierLabel});

  final SaleEntity sale;
  final String? cashierLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final completed = sale.status == 'completed';
    final color = completed ? const Color(0xFF166534) : const Color(0xFFB91C1C);
    return _DetailPanel(
      color: const Color(0xFFEAF1FC),
      child: Row(
        children: [
          const _DetailIcon(Icons.receipt_long_outlined),
          const SizedBox(width: 10),
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(sale.folio,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    Text(_date(sale.createdAt),
                        style: theme.textTheme.bodySmall),
                    if (cashierLabel != null)
                      Text('Vendió: $cashierLabel',
                          style: theme.textTheme.bodySmall),
                    Text(
                      'Pago: ${formatPaymentMethodLabel(sale.paymentMethod)}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: completed
                        ? const Color(0xFFDCFCE7)
                        : const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(completed ? Icons.check : Icons.close,
                          size: 16, color: color),
                      const SizedBox(width: 4),
                      Flexible(
                          child: Text(_status(sale),
                              style: theme.textTheme.labelMedium?.copyWith(
                                  color: color, fontWeight: FontWeight.w700))),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final _notesProvider = FutureProvider.autoDispose
    .family<List<({String content, DateTime createdAt})>, SaleEntity>(
        (ref, sale) {
  return ref.watch(salesRepositoryProvider).getSaleNotes(sale);
});

class SaleDetailScreen extends ConsumerStatefulWidget {
  const SaleDetailScreen({super.key, required this.saleId});

  final String saleId;

  @override
  ConsumerState<SaleDetailScreen> createState() => _SaleDetailScreenState();
}

class _SaleDetailScreenState extends ConsumerState<SaleDetailScreen> {
  bool _busy = false;

  Future<void> _editHistory(SaleEntity sale, {required bool cancel}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      var input = '';
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(cancel ? 'Cancelar venta' : 'Agregar nota'),
          content: TextField(
            autofocus: true,
            maxLength: 1000,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: cancel ? 'Motivo de cancelación' : 'Nota',
              helperText:
                  cancel ? 'Los artículos volverán al inventario.' : null,
              helperMaxLines: 2,
            ),
            onChanged: (value) => input = value,
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Volver')),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(cancel ? 'Confirmar cancelación' : 'Guardar nota'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      final session = ref.read(authControllerProvider).session;
      if (session?.company.id != sale.companyId ||
          session?.activeStore?.id != sale.storeId) {
        return;
      }
      await ref.read(salesRepositoryProvider).updateSaleHistory(
            companyId: sale.companyId,
            storeId: sale.storeId,
            saleId: sale.id,
            text: input,
            cancel: cancel,
          );
      if (!mounted) return;
      ref.invalidate(_detailProvider(sale.id));
      ref.invalidate(_notesProvider(sale));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(error is SaleValidationException
            ? error.message
            : 'No se pudo guardar el cambio.'),
      ));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = _detailProvider(widget.saleId);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        shape: const Border(),
        title: const Text('Detalle de venta',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ref.watch(provider).when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stack) => Center(
              child: TextButton(
                onPressed: () => ref.invalidate(provider),
                child: const Text('No se pudo cargar. Reintentar'),
              ),
            ),
            data: (sale) {
              if (sale == null) {
                return const Center(child: Text('Venta no encontrada.'));
              }
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _SaleDetailHeader(
                    sale: sale,
                    cashierLabel: _cashierLabel(
                      sale,
                      ref.watch(authControllerProvider).session,
                    ),
                  ),
                  if (sale.cancellationReason != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text('Motivo: ${sale.cancellationReason}'),
                    ),
                  if (sale.notes != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text('Nota: ${sale.notes}'),
                    ),
                  const SizedBox(height: 16),
                  Text(
                    'Productos (${sale.items.length})',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  _DetailPanel(
                    child: Column(
                      children: [
                        for (final (index, item) in sale.items.indexed) ...[
                          if (index > 0) const Divider(height: 1),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const _DetailIcon(Icons.sell_outlined),
                            title: Text(item.productNameSnapshot,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            subtitle: Text(
                              '${formatScaledQuantity(item.quantity, item.quantityScale, item.unitSnapshot)}'
                              ' × ${formatCentsMxn(item.unitPriceCents)}',
                            ),
                            trailing: Text(formatCentsMxn(item.subtotalCents),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _DetailPanel(
                    color: const Color(0xFFE0ECFC),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('Total',
                              style: Theme.of(context).textTheme.titleLarge),
                        ),
                        Flexible(
                          flex: 2,
                          child: Text(formatCentsMxn(sale.totalCents),
                              textAlign: TextAlign.end,
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w800)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _DetailPanel(
                      child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text('Notas posteriores',
                              style: Theme.of(context).textTheme.titleMedium),
                          OutlinedButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _editHistory(sale, cancel: false),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text('Agregar nota'),
                          ),
                        ],
                      ),
                      ...ref.watch(_notesProvider(sale)).when<List<Widget>>(
                            loading: () => [const LinearProgressIndicator()],
                            error: (error, stack) => [
                              TextButton(
                                onPressed: () =>
                                    ref.invalidate(_notesProvider(sale)),
                                child:
                                    const Text('Reintentar la carga de notas'),
                              )
                            ],
                            data: (notes) => [
                              if (notes.isEmpty)
                                const Text('Sin notas posteriores.'),
                              for (final note in notes)
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(note.content),
                                  subtitle: Text(_date(note.createdAt)),
                                ),
                            ],
                          ),
                    ],
                  )),
                  if (sale.status == 'completed') ...[
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error,
                        backgroundColor: Theme.of(context).colorScheme.surface,
                      ),
                      onPressed:
                          _busy ? null : () => _editHistory(sale, cancel: true),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Cancelar venta'),
                    ),
                  ],
                ],
              );
            },
          ),
    );
  }
}
