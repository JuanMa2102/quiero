import 'package:drift/drift.dart';
import 'package:vendo/core/database/vendo_database.dart';
import 'package:vendo/features/sales/domain/sale_models.dart';

class DailySaleLine {
  const DailySaleLine(this.sale, this.item, this.categoryId, this.categoryName);

  final LocalSale sale;
  final LocalSaleItem item;
  final String? categoryId;
  final String? categoryName;
}

Stream<List<DailySaleLine>> watchDailySaleLines(
  VendoDatabase db, {
  required String companyId,
  required String storeId,
  required DateTime day,
}) =>
    watchSaleLinesByDateRange(
      db,
      companyId: companyId,
      storeId: storeId,
      firstDay: day,
      lastDay: day,
    );

Stream<List<DailySaleLine>> watchSaleLinesByDateRange(
  VendoDatabase db, {
  required String companyId,
  required String storeId,
  required DateTime firstDay,
  required DateTime lastDay,
}) {
  // Construir ambos límites en hora local evita asumir días de 24 horas.
  final start = DateTime(firstDay.year, firstDay.month, firstDay.day);
  final end = DateTime(lastDay.year, lastDay.month, lastDay.day + 1);
  final sales = db.localSales;
  final items = db.localSaleItems;
  final products = db.localProducts;
  final categories = db.localCategories;
  final query = db.select(sales).join([
    innerJoin(
        items,
        items.saleId.equalsExp(sales.id) &
            items.companyId.equalsExp(sales.companyId) &
            items.storeId.equalsExp(sales.storeId)),
    leftOuterJoin(
        products,
        products.id.equalsExp(items.productId) &
            products.companyId.equalsExp(sales.companyId) &
            products.storeId.equalsExp(sales.storeId)),
    leftOuterJoin(
        categories,
        categories.id.equalsExp(products.categoryId) &
            categories.companyId.equalsExp(sales.companyId) &
            categories.storeId.equalsExp(sales.storeId)),
  ])
    ..where(sales.companyId.equals(companyId) &
        sales.storeId.equals(storeId) &
        sales.createdAt.isBiggerOrEqualValue(start) &
        sales.createdAt.isSmallerThanValue(end))
    ..orderBy(
        [OrderingTerm.desc(sales.createdAt), OrderingTerm.desc(sales.id)]);

  return query.watch().map((rows) => [
        for (final row in rows)
          DailySaleLine(
            row.readTable(sales),
            row.readTable(items),
            row.readTableOrNull(products)?.categoryId,
            row.readTableOrNull(categories)?.name,
          ),
      ]);
}

class DailyTotals {
  DailyTotals(Iterable<DailySaleLine> lines) {
    final completed = <String>{};
    final cancelled = <String>{};
    for (final line in lines) {
      final item = line.item;
      if (line.sale.status == 'cancelled') {
        cancelled.add(line.sale.id);
        cancelledCents += item.subtotalCents;
        continue;
      }
      if (line.sale.status != 'completed') continue;
      completed.add(line.sale.id);
      incomeCents += item.subtotalCents;
      final unitCost = item.unitCostCents;
      if (unitCost == null) {
        missingCostLines++;
      } else {
        costCents += computeLineSubtotalCents(
          unitPriceCents: unitCost,
          quantity: item.quantity,
          quantityScale: item.quantityScale,
        );
        incomeWithCostCents += item.subtotalCents;
        pricedLines++;
      }
      final product = products.putIfAbsent(
        item.productId,
        () => DailyProductTotals(item.productNameSnapshot),
      );
      product.incomeCents += item.subtotalCents;
    }
    saleCount = completed.length;
    cancelledCount = cancelled.length;
  }

  int incomeCents = 0;
  int costCents = 0;
  int incomeWithCostCents = 0;
  int pricedLines = 0;
  int missingCostLines = 0;
  int saleCount = 0;
  int cancelledCount = 0;
  int cancelledCents = 0;
  final products = <String, DailyProductTotals>{};

  int get grossProfitCents => incomeWithCostCents - costCents;
  int get averageCents =>
      saleCount == 0 ? 0 : (incomeCents + saleCount ~/ 2) ~/ saleCount;
}

class DailyProductTotals {
  DailyProductTotals(this.name);

  final String name;
  int incomeCents = 0;
}

class SoldProductTotals {
  SoldProductTotals(LocalSaleItem item, {this.categoryId, this.categoryName})
      : name = item.productNameSnapshot,
        sku = item.skuSnapshot,
        unit = item.unitSnapshot,
        quantityScale = item.quantityScale;

  final String name;
  final String sku;
  final String unit;
  final int quantityScale;
  final String? categoryId;
  final String? categoryName;
  int quantity = 0;
  int incomeCents = 0;
  int grossProfitCents = 0;
  int linesWithCost = 0;
  int linesWithoutCost = 0;
}

List<SoldProductTotals> summarizeSoldProducts(Iterable<DailySaleLine> lines) {
  final groups = <(String, String, int), SoldProductTotals>{};
  for (final line in lines) {
    if (line.sale.status != 'completed') continue;
    final item = line.item;
    final key = (item.productId, item.unitSnapshot, item.quantityScale);
    final totals = groups.putIfAbsent(
      key,
      () => SoldProductTotals(item,
          categoryId: line.categoryId, categoryName: line.categoryName),
    );
    totals.quantity += item.quantity;
    totals.incomeCents += item.subtotalCents;
    final cost = item.unitCostCents;
    if (cost == null) {
      totals.linesWithoutCost++;
    } else {
      totals.linesWithCost++;
      totals.grossProfitCents += item.subtotalCents -
          computeLineSubtotalCents(
            unitPriceCents: cost,
            quantity: item.quantity,
            quantityScale: item.quantityScale,
          );
    }
  }
  return groups.values.toList()
    ..sort((a, b) {
      final byIncome = b.incomeCents.compareTo(a.incomeCents);
      return byIncome == 0 ? a.name.compareTo(b.name) : byIncome;
    });
}
