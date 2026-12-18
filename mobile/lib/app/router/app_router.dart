import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vendo/features/auth/presentation/auth_controller.dart';
import 'package:vendo/features/auth/presentation/change_password_screen.dart';
import 'package:vendo/features/auth/presentation/invite_staff_screen.dart';
import 'package:vendo/features/auth/presentation/login_screen.dart';
import 'package:vendo/features/auth/presentation/password_recovery_screen.dart';
import 'package:vendo/features/auth/presentation/register_screen.dart';
import 'package:vendo/features/auth/presentation/store_selector_screen.dart';
import 'package:vendo/features/auth/presentation/team_recovery_screen.dart';
import 'package:vendo/features/products/presentation/catalog_screen.dart';
import 'package:vendo/features/products/presentation/product_form_screen.dart';
import 'package:vendo/features/products/presentation/sync_status_screen.dart';
import 'package:vendo/features/sales/presentation/daily_summary_screen.dart';
import 'package:vendo/features/sales/presentation/new_sale_screen.dart';
import 'package:vendo/features/sales/presentation/sales_history_screen.dart';
import 'package:vendo/features/sales/presentation/sold_products_screen.dart';
import 'package:vendo/features/scanner/presentation/barcode_scanner_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authControllerProvider);

  return GoRouter(
    initialLocation: '/sales',
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final isAuthRoute =
          loc == '/login' || loc == '/register' || loc == '/recover-password';

      if (!authState.isAuthenticated) {
        return isAuthRoute ? null : '/login';
      }

      if (!authState.hasSelectedStore) {
        return loc == '/stores' ? null : '/stores';
      }

      if (isAuthRoute || loc == '/stores') {
        return '/sales';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => RegisterScreen(
          initialInviteToken: state.uri.queryParameters['token'],
        ),
      ),
      GoRoute(
        path: '/recover-password',
        builder: (context, state) => PasswordRecoveryScreen(
          initialUsername: state.uri.queryParameters['username'],
        ),
      ),
      GoRoute(
        path: '/stores',
        builder: (context, state) => const StoreSelectorScreen(),
      ),
      GoRoute(
        path: '/scanner',
        builder: (context, state) => BarcodeScannerScreen(
          continuousSales: state.uri.queryParameters['mode'] == 'sale',
        ),
      ),
      GoRoute(
        path: '/sync',
        builder: (context, state) => const SyncStatusScreen(),
      ),
      GoRoute(
        path: '/sales/new-product',
        builder: (context, state) => ProductFormScreen(
          initialBarcode: state.uri.queryParameters['barcode'],
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _MainShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/sales',
                builder: (context, state) => const NewSaleScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/inventory',
                builder: (context, state) => const CatalogScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (context, state) => ProductFormScreen(
                      initialBarcode: state.uri.queryParameters['barcode'],
                    ),
                  ),
                  GoRoute(
                    path: 'edit/:productId',
                    builder: (context, state) => ProductFormScreen(
                      productId: state.pathParameters['productId'],
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/history',
                builder: (context, state) => const SalesHistoryScreen(),
                routes: [
                  GoRoute(
                    path: ':saleId',
                    builder: (context, state) => SaleDetailScreen(
                      saleId: state.pathParameters['saleId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/more',
                builder: (context, state) => DailySummaryScreen(
                  key: ValueKey(authState.session?.activeStore?.id),
                ),
                routes: [
                  GoRoute(
                    path: 'sold-products',
                    builder: (context, state) => const SoldProductsScreen(),
                  ),
                  GoRoute(
                    path: 'invite-staff',
                    builder: (context, state) => const InviteStaffScreen(),
                  ),
                  GoRoute(
                    path: 'team-recovery',
                    builder: (context, state) => const TeamRecoveryScreen(),
                  ),
                  GoRoute(
                    path: 'change-password',
                    builder: (context, state) => const ChangePasswordScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class _MainShellScaffold extends StatelessWidget {
  const _MainShellScaffold({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: (index) {
            navigationShell.goBranch(
              index,
              initialLocation: index == navigationShell.currentIndex,
            );
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.point_of_sale_outlined),
              selectedIcon: Icon(Icons.point_of_sale),
              label: 'Ventas',
            ),
            NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2),
              label: 'Almacén',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Historial',
            ),
            NavigationDestination(
              icon: Icon(Icons.grid_view_outlined),
              selectedIcon: Icon(Icons.grid_view),
              label: 'Más',
            ),
          ],
        ),
      ),
    );
  }
}
