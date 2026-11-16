import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/providers.dart';

class _Slide {
  const _Slide(this.image, this.alt, this.title, this.text, this.focus);
  final String image;
  final String alt;
  final String title;
  final String text;
  final Alignment focus;
}

const _slides = [
  _Slide(
    'assets/images/slide-3.webp',
    'Une personne de dos aux cheveux bouclés, un drapeau arc-en-ciel sur les épaules, face à un coucher de soleil dans une rue calme.',
    'Un espace sûr pour parler',
    'Échangez avec d’autres personnes LGBTQ, à votre rythme, sans jugement. Vous restez maître de ce que vous partagez.',
    Alignment(0, -0.3),
  ),
  _Slide(
    'assets/images/slide-1.webp',
    'Gros plan sur une main qui tient un drapeau arc-en-ciel, un poignet orné d’une montre.',
    'Apprendre à se protéger',
    'Des fiches éducatives et des bandes dessinées pour reconnaître les violences en ligne et savoir quoi faire.',
    Alignment(0, -0.4),
  ),
  _Slide(
    'assets/images/slide-2.webp',
    'Un jeune homme de profil, le regard au loin, un drapeau arc-en-ciel drapé sur les épaules, devant un mur de pierre.',
    'Demander de l’aide, en confidentialité',
    'Créez une alerte par un simple chat, avec ou sans adresse e-mail. Votre anonymat est respecté.',
    Alignment(0.3, -0.4),
  ),
  _Slide(
    'assets/images/slide-4.webp',
    'Une personne aux tresses roses, les yeux fermés, la tête posée sur ses mains, enveloppée dans un drapeau arc-en-ciel devant une fresque murale.',
    'Vous avez votre place ici',
    'Lesbiennes, gays, bi, trans… la communauté vous accueille. Choisissez un pseudonyme : votre nom n’est jamais demandé.',
    Alignment(-0.2, -0.4),
  ),
];

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _page = PageController();
  int _i = 0;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _finish() {
    ref.read(prefsProvider).onboardingDone = true;
    context.go('/login');
  }

  void _next() {
    if (_i >= _slides.length - 1) {
      _finish();
    } else {
      _page.nextPage(
        duration: MediaQuery.of(context).disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final last = _i == _slides.length - 1;
    return Scaffold(
      backgroundColor: GnPalette.ink,
      body: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _page,
            itemCount: _slides.length,
            onPageChanged: (i) => setState(() => _i = i),
            itemBuilder: (_, i) {
              final s = _slides[i];
              return Semantics(
                container: true,
                label: 'Diapositive ${i + 1} sur ${_slides.length}',
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      s.image,
                      fit: BoxFit.cover,
                      alignment: s.focus,
                      semanticLabel: s.alt,
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0.0, 0.35, 0.62, 1.0],
                          colors: [
                            Color(0x99000000),
                            Color(0x00000000),
                            Color(0xCC0B0B14),
                            Color(0xFF0B0B14),
                          ],
                        ),
                      ),
                    ),
                    LayoutBuilder(
                      builder: (context, box) => Padding(
                        padding: const EdgeInsets.only(bottom: 150),
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          // Le texte ne remonte jamais sous le logo / « Passer » :
                          // il défile si la fenêtre est basse ou le texte agrandi.
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight: (box.maxHeight - 150 - 96).clamp(
                                120.0,
                                2000.0,
                              ),
                            ),
                            child: SingleChildScrollView(
                              reverse: true,
                              padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Semantics(
                                    header: true,
                                    child: Text(
                                      s.title,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontFamily: 'Montserrat',
                                        fontWeight: FontWeight.w800,
                                        fontSize: 27,
                                        height: 1.15,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    s.text,
                                    style: const TextStyle(
                                      color: Color(0xFFE9E6F5),
                                      fontSize: 16,
                                      height: 1.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          Align(
            alignment: Alignment.topCenter,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
                child: Row(
                  children: [
                    Image.asset(
                      'assets/images/logo-blanc.png',
                      height: 28,
                      semanticLabel: 'GANXÔ',
                    ),
                    const Spacer(),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _finish,
                      child: const Text('Passer'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      label: 'Diapositive ${_i + 1} sur ${_slides.length}',
                      liveRegion: true,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < _slides.length; i++)
                            Container(
                              width: i == _i ? 26 : 9,
                              height: 9,
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              decoration: BoxDecoration(
                                color: i == _i
                                    ? Colors.white
                                    : const Color(0x80FFFFFF),
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: GnPalette.ink,
                          minimumSize: const Size.fromHeight(54),
                        ),
                        onPressed: _next,
                        child: Text(last ? 'Commencer' : 'Suivant'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
