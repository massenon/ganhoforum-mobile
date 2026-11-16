import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/config.dart';
import '../../core/providers.dart';

/// Écran de lancement : fond nuit, logo, filet arc-en-ciel animé.
/// Attend la fin du démarrage (jeton, profil) puis choisit la première page.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});
  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  bool _minDone = false;
  bool _statusWaitOver = false;
  bool _gone = false;

  @override
  void initState() {
    super.initState();
    _c.forward();
    Future.delayed(const Duration(milliseconds: 1500), () {
      _minDone = true;
      _maybeContinue();
    });
    // Ne pas attendre indéfiniment l'état du service.
    Future.delayed(const Duration(seconds: 4), () {
      _statusWaitOver = true;
      _maybeContinue();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _maybeContinue() {
    if (_gone || !_minDone || !mounted) return;
    final auth = ref.read(authProvider);
    if (auth.status == AuthStatus.loading) return;
    final st = ref.read(serverStatusProvider);
    if (st.isLoading && !_statusWaitOver) return;
    final info = st.value;
    if (info != null &&
        (info.maintenance ||
            _isOlder(AppConfig.appVersion, info.minAppVersion))) {
      return; // l'écran affiche le message de blocage
    }
    _gone = true;
    final prefs = ref.read(prefsProvider);
    if (auth.isAuthenticated) {
      context.go('/feed');
    } else if (!prefs.onboardingDone) {
      context.go('/onboarding');
    } else if (ref.read(guestChoiceProvider)) {
      context.go('/feed');
    } else {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider, (_, _) => _maybeContinue());
    ref.listen(serverStatusProvider, (_, _) => _maybeContinue());
    final status = ref.watch(serverStatusProvider).value;
    final reduce = MediaQuery.of(context).disableAnimations;
    if (reduce) _c.value = 1;
    final needsUpdate =
        status != null && _isOlder(AppConfig.appVersion, status.minAppVersion);
    return Scaffold(
      backgroundColor: GnPalette.ink,
      body: Semantics(
        label: 'Chargement de GANXÔ Forum',
        child: Center(
          child: needsUpdate
              ? _Message(
                  title: 'Mise à jour nécessaire',
                  onRetry: null,
                  text:
                      'Cette version de GANXÔ Forum n’est plus prise en charge. '
                      'Installez la dernière version depuis le Play Store.',
                )
              : (status?.maintenance ?? false)
              ? _Message(
                  title: 'Maintenance en cours',
                  onRetry: () => ref.invalidate(serverStatusProvider),
                  text:
                      'Le forum revient dans un instant. Les contenus éducatifs '
                      'et l’alerte restent à votre disposition dès son retour.',
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/images/logo-blanc.png',
                      width: 210,
                      semanticLabel: 'GANXÔ',
                    ),
                    const SizedBox(height: 22),
                    AnimatedBuilder(
                      animation: _c,
                      builder: (_, _) => ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: SizedBox(
                          width: 190 * Curves.easeOut.transform(_c.value),
                          height: 6,
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: GnPalette.spectrum,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Forum',
                      style: TextStyle(
                        color: Color(0xFFB9B4D0),
                        fontFamily: 'Montserrat',
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        letterSpacing: 3,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  static bool _isOlder(String current, String min) {
    List<int> p(String v) =>
        v.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final a = p(current), b = p(min);
    for (var i = 0; i < 3; i++) {
      final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
      if (x != y) return x < y;
    }
    return false;
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.title, required this.text, this.onRetry});
  final String title;
  final String text;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(28),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/images/logo-blanc.png',
          width: 160,
          semanticLabel: 'GANXÔ',
        ),
        const SizedBox(height: 24),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontFamily: 'Montserrat',
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFFB9B4D0),
            fontSize: 15,
            height: 1.5,
          ),
        ),
        if (onRetry != null) ...[
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: GnPalette.ink,
            ),
            onPressed: onRetry,
            child: const Text('Réessayer'),
          ),
        ],
      ],
    ),
  );
}
