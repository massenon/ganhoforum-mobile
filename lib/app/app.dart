import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/providers.dart';
import '../features/alert/alert_controller.dart';
import 'router.dart';
import 'theme.dart';

/// Mode d'affichage : système, clair ou nuit (mémorisé).
class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    switch (ref.read(prefsProvider).themeMode) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  void set(ThemeMode m) {
    ref.read(prefsProvider).themeMode = switch (m) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    state = m;
  }
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

class GanhoApp extends ConsumerStatefulWidget {
  const GanhoApp({super.key, this.routerOverride});

  /// Pour les tests.
  final GoRouter? routerOverride;

  @override
  ConsumerState<GanhoApp> createState() => _GanhoAppState();
}

class _GanhoAppState extends ConsumerState<GanhoApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Démarrage : jeton, profil, appareil.
    Future.microtask(() => ref.read(authProvider.notifier).bootstrap());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Renvoie les alertes restées en file d'attente (coupure réseau).
      ref.read(alertQueueRunnerProvider).flush();
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = widget.routerOverride ?? ref.watch(routerProvider);
    final mode = ref.watch(themeModeProvider);
    return MaterialApp.router(
      title: 'GANXÔ Forum',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      themeMode: mode,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) {
        // Taille de texte système respectée, plafonnée pour garder la mise en page.
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: mq.textScaler.clamp(
              minScaleFactor: 1,
              maxScaleFactor: 1.6,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
