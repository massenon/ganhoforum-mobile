import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/config.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/ui/widgets.dart';

/// Connexion (identifiant + mot de passe). Pas d'inscription dans l'application :
/// « Créer un compte » ouvre le site dans le navigateur.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _id = TextEditingController();
  final _pw = TextEditingController();
  bool _show = false;
  bool _busy = false;
  String? _error;
  String? _idError;
  String? _pwError;

  @override
  void dispose() {
    _id.dispose();
    _pw.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _idError = null;
      _pwError = null;
    });
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      await ref.read(authProvider.notifier).login(_id.text, _pw.text);
      // La redirection du routeur ouvre le Fil.
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _idError = e.fieldError('identifier');
        _pwError = e.fieldError('password');
        _error = (_idError == null && _pwError == null)
            ? e.displayMessage
            : null;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final notice = ref.watch(authProvider.select((s) => s.notice));
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const RainbowRule(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Image.asset(
                          dark
                              ? 'assets/images/logo-blanc.png'
                              : 'assets/images/logo-couleur.png',
                          height: 40,
                          alignment: Alignment.centerLeft,
                          semanticLabel: 'GANXÔ',
                        ),
                        const SizedBox(height: 22),
                        Semantics(
                          header: true,
                          child: Text(
                            'Connexion au forum',
                            style: context.tt.headlineMedium,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Un espace sûr pour les personnes LGBTQ. Votre nom n’est jamais demandé.',
                          style: context.tt.bodyMedium,
                        ),
                        if (notice != null) ...[
                          const SizedBox(height: 14),
                          _Notice(notice),
                        ],
                        const SizedBox(height: 22),
                        Form(
                          key: _form,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Adresse e-mail ou nom d’utilisateur',
                                style: context.tt.labelLarge,
                              ),
                              const SizedBox(height: 6),
                              Semantics(
                                label: 'Adresse e-mail ou nom d’utilisateur',
                                child: TextFormField(
                                  controller: _id,
                                  autofillHints: const [AutofillHints.username],
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  decoration: InputDecoration(
                                    hintText:
                                        'vous@exemple.org ou votre pseudo',
                                    errorText: _idError,
                                  ),
                                  validator: (v) => (v ?? '').trim().isEmpty
                                      ? 'Saisissez votre e-mail ou votre pseudo.'
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Mot de passe',
                                style: context.tt.labelLarge,
                              ),
                              const SizedBox(height: 6),
                              Semantics(
                                label: 'Mot de passe',
                                child: TextFormField(
                                  controller: _pw,
                                  obscureText: !_show,
                                  autofillHints: const [AutofillHints.password],
                                  textInputAction: TextInputAction.done,
                                  enableSuggestions: false,
                                  autocorrect: false,
                                  onFieldSubmitted: (_) => _submit(),
                                  decoration: InputDecoration(
                                    hintText: 'Votre mot de passe',
                                    errorText: _pwError,
                                    suffixIcon: TextButton(
                                      onPressed: () =>
                                          setState(() => _show = !_show),
                                      child: Text(
                                        _show ? 'Masquer' : 'Afficher',
                                      ),
                                    ),
                                  ),
                                  validator: (v) => (v ?? '').isEmpty
                                      ? 'Saisissez votre mot de passe.'
                                      : null,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              _error!,
                              style: context.tt.bodyMedium?.copyWith(
                                color: context.gn.danger,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        BlockButton(
                          label: 'Se connecter',
                          onPressed: _submit,
                          loading: _busy,
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () => openExternal(
                              context,
                              AppConfig.forgotPasswordUrl,
                            ),
                            child: const Text('Mot de passe oublié ?'),
                          ),
                        ),
                        const Divider(height: 28),
                        OutlinedButton(
                          onPressed: () =>
                              openExternal(context, AppConfig.signUpUrl),
                          child: const Text('Créer un compte'),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'L’inscription se fait sur le site, dans votre navigateur.',
                          style: context.tt.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: context.gn.bg2,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: context.gn.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Sans compte', style: context.tt.titleSmall),
                              const SizedBox(height: 4),
                              Text(
                                'Fiches éducatives, bandes dessinées et alerte VBG sont accessibles sans vous connecter.',
                                style: context.tt.bodyMedium,
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  FilledButton(
                                    onPressed: () {
                                      ref
                                          .read(guestChoiceProvider.notifier)
                                          .choose();
                                      context.go('/education');
                                    },
                                    child: const Text('Continuer sans compte'),
                                  ),
                                  OutlinedButton(
                                    onPressed: () {
                                      ref
                                          .read(guestChoiceProvider.notifier)
                                          .choose();
                                      context.go('/alert');
                                    },
                                    child: const Text('Créer une alerte VBG'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          alignment: WrapAlignment.center,
                          children: [
                            TextButton(
                              onPressed: () => openExternal(
                                context,
                                '${AppConfig.siteBase}/terms_of_use',
                              ),
                              child: const Text('Conditions d’utilisation'),
                            ),
                            TextButton(
                              onPressed: () => openExternal(
                                context,
                                '${AppConfig.siteBase}/privacy_policy',
                              ),
                              child: const Text('Confidentialité'),
                            ),
                            TextButton(
                              onPressed: () => openExternal(
                                context,
                                '${AppConfig.siteBase}/cookies_policy',
                              ),
                              child: const Text('Cookies'),
                            ),
                          ],
                        ),
                      ],
                    ),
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

class _Notice extends StatelessWidget {
  const _Notice(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.gn.bg2,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.gn.border2),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: context.cs.primary,
            semanticLabel: '',
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: context.tt.bodyMedium)),
        ],
      ),
    ),
  );
}
