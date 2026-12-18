import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:vendo/core/database/sync_tables.dart';

part 'vendo_database.g.dart';

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'vendo_local.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}

@DriftDatabase(
  tables: [
    LocalStores,
    LocalCategories,
    LocalProducts,
    LocalStockMovements,
    LocalSales,
    LocalSaleItems,
    SyncOutbox,
    SyncCheckpoints,
    LocalQuickSaleSections,
    LocalQuickSaleProducts,
    LocalQuickSaleUserFavorites,
    LocalAppSettings,
  ],
)
class VendoDatabase extends _$VendoDatabase {
  VendoDatabase([QueryExecutor? executor])
      : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 12;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await customStatement(
            'CREATE UNIQUE INDEX IF NOT EXISTS idx_local_products_store_sku '
            'ON local_products(store_id, sku)',
          );
          await customStatement(
            'CREATE UNIQUE INDEX IF NOT EXISTS idx_local_products_store_barcode '
            'ON local_products(store_id, barcode) WHERE barcode IS NOT NULL',
          );
          await _createSalesIndexes();
          await _createSaleNotes();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(localSales);
            await m.createTable(localSaleItems);
            await m.addColumn(localStockMovements, localStockMovements.saleId);
            await m.addColumn(
                localStockMovements, localStockMovements.saleItemId);
            await _createSalesIndexes();
          }
          if (from < 3) await _createSaleNotes();
          if (from < 4) {
            await m.addColumn(syncCheckpoints, syncCheckpoints.lastSalesPullAt);
          }
          if (from < 5) {
            if (from >= 2) {
              await m.addColumn(localSales, localSales.createdByUserName);
            }
            await customStatement(
              'UPDATE sync_checkpoints SET last_sales_pull_at = NULL',
            );
          }
          if (from < 6) {
            if (from >= 2) {
              await m.addColumn(localSales, localSales.paymentMethod);
            }
            await customStatement(
              'UPDATE sync_checkpoints SET last_sales_pull_at = NULL',
            );
          }
          if (from < 7) {
            await m.createTable(localQuickSaleProducts);
            await customStatement('''
              INSERT OR IGNORE INTO local_quick_sale_products (
                product_id, company_id, store_id, is_favorite, applied_count, last_applied_at
              )
              SELECT
                i.product_id,
                s.company_id,
                s.store_id,
                0,
                COUNT(*),
                MAX(s.created_at)
              FROM local_sale_items i
              JOIN local_sales s ON s.id = i.sale_id
              WHERE s.status = 'completed'
              GROUP BY i.product_id, s.company_id, s.store_id
            ''');
          }
          if (from < 8) {
            await m.createTable(localQuickSaleSections);
            if (from == 7) {
              await m.addColumn(
                localQuickSaleProducts,
                localQuickSaleProducts.sectionId,
              );
            }
          }
          if (from < 9) {
            if (from >= 7) {
              await m.addColumn(
                localQuickSaleProducts,
                localQuickSaleProducts.isQuickSale,
              );
            }
            await customStatement(
              'UPDATE local_quick_sale_products '
              'SET is_quick_sale = 1 '
              'WHERE is_favorite = 1 OR section_id IS NOT NULL',
            );
          }
          if (from < 10) {
            if (from >= 8) {
              await m.addColumn(
                localQuickSaleSections,
                localQuickSaleSections.iconEmoji,
              );
            }
          }
          if (from < 11) {
            await m.createTable(localQuickSaleUserFavorites);
            if (from >= 8) {
              await m.addColumn(
                localQuickSaleSections,
                localQuickSaleSections.updatedAt,
              );
              await m.addColumn(
                localQuickSaleSections,
                localQuickSaleSections.deletedAt,
              );
            }
            if (from >= 7) {
              await m.addColumn(
                localQuickSaleProducts,
                localQuickSaleProducts.updatedAt,
              );
            }
            await customStatement(
              'UPDATE sync_checkpoints SET last_pull_at = NULL',
            );
          }
          if (from < 12) {
            await m.createTable(localAppSettings);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          await _createCatalogQuickSaleIndexes();
        },
      );

  Future<void> _createCatalogQuickSaleIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_local_products_store_active_name '
      'ON local_products(company_id, store_id, is_active, name)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_local_quick_sale_section '
      'ON local_quick_sale_products(company_id, store_id, section_id, is_favorite, is_quick_sale)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_local_quick_sale_user_fav '
      'ON local_quick_sale_user_favorites(company_id, store_id, user_id, is_favorite)',
    );
  }

  Future<void> _createSaleNotes() => customStatement(
        'CREATE TABLE IF NOT EXISTS local_sale_notes ('
        'id TEXT NOT NULL PRIMARY KEY, sale_id TEXT NOT NULL REFERENCES local_sales(id), '
        'content TEXT NOT NULL, created_at TEXT NOT NULL)',
      );

  Future<void> _createSalesIndexes() async {
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_local_sales_store_folio '
      'ON local_sales(store_id, folio)',
    );
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_local_sales_store_operation '
      'ON local_sales(store_id, operation_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_local_sale_items_sale_id '
      'ON local_sale_items(sale_id)',
    );
  }
}
