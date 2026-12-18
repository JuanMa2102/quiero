import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vendo/app/router/app_router.dart';
import 'package:vendo/app/theme/vendo_theme.dart';
import 'package:vendo/features/products/presentation/catalog_controller.dart';

class VendoApp extends ConsumerStatefulWidget {
  const VendoApp({super.key});

  @override
  ConsumerState<VendoApp> createState() => _VendoAppState();
}

class _VendoAppState extends ConsumerState<VendoApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final coordinator = ref.read(autoSyncCoordinatorProvider);
    if (state == AppLifecycleState.resumed) {
      coordinator.onAppResumed();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      coordinator.onAppPaused();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(autoSyncCoordinatorProvider);
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Quiero',
      debugShowCheckedModeBanner: false,
      theme: buildVendoLightTheme(),
      locale: const Locale('es', 'MX'),
      supportedLocales: const [Locale('es', 'MX')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
    );
  }
}
