import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/config.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/ui/widgets.dart';

/// Suppression du compte dans l'application (`DELETE me`).
/// Information, mot de passe, case de confirmation explicite, bouton rouge.
class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});
  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _pw = TextEditingController();
  bool _confirm = false;
  bool _show = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _pw.dispose();
    super.dispose();
  }

  bool get _ready => _confirm && _pw.text.isNotEmpty && !_busy;

  Future<void> _delete() async {
    if (!_ready) return;
    // Capturé avant l'attente : l'écran disparaît quand la session est purgée.
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authProvider.notifier).deleteAccount(_pw.text);
      // Laisse le routeur revenir à l'accueil (il efface les messages en cours).
      await WidgetsBinding.instance.endOfFrame;
      await WidgetsBinding.instance.endOfFrame;
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(
          duration: Duration(seconds: 8),
          content: Text(
            'Votre compte a été supprimé. Les données de l’application ont été effacées de ce téléphone.',
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.fieldError('password') ??
            (e.code == 'admin_account'
                ? 'Un compte administrateur se supprime depuis le panneau d’administration du site.'
                : e.displayMessage);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gn;
    return Scaffold(
      appBar: AppBar(title: const Text('Supprimer mon compte')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Text(
              'Cette action est définitive',
              style: context.tt.headlineSmall,
            ),
            const SizedBox(height: 10),
            _Info(
              icon: Icons.delete_outline_rounded,
              title: 'Ce qui est supprimé',
              text:
                  'Votre compte, vos publications et réponses, vos « j’aime », '
                  'vos abonnements, vos messages privés, vos signets, vos '
                  'notifications, vos signalements et blocages, vos sessions, '
                  'ainsi que les appareils et le suivi de vos alertes liés à '
                  'ce compte.',
            ),
            _Info(
              icon: Icons.inventory_2_outlined,
              title: 'Ce qui est conservé',
              text:
                  'Les alertes VBG déjà remises à l’association GANHO restent '
                  'chez l’association : elles sont traitées selon la durée de '
                  'conservation de la politique de confidentialité. Elles ne '
                  'sont pas effacées par cette suppression.',
            ),
            _Info(
              icon: Icons.phone_android_rounded,
              title: 'Sur ce téléphone',
              text:
                  'L’application efface aussi son jeton de connexion, '
                  'l’identifiant de l’appareil, ses préférences et son cache, '
                  'puis revient à l’accueil.',
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _pw,
              obscureText: !_show,
              enableSuggestions: false,
              autocorrect: false,
              autofillHints: const [AutofillHints.password],
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(
                labelText: 'Mot de passe actuel',
                hintText: 'Votre mot de passe',
                errorText: _error,
                suffixIcon: TextButton(
                  onPressed: () => setState(() => _show = !_show),
                  child: Text(_show ? 'Masquer' : 'Afficher'),
                ),
              ),
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _confirm,
              onChanged: _busy ? null : (v) => setState(() => _confirm = v == true),
              title: Text(
                'Je comprends que mon compte et mes contenus seront supprimés définitivement.',
                style: context.tt.bodyMedium,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: g.danger,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: g.chip,
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: _ready ? _delete : null,
                child: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Supprimer définitivement mon compte'),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: _busy ? null : () => Navigator.of(context).maybePop(),
                child: const Text('Annuler, garder mon compte'),
              ),
            ),
            const Divider(height: 28),
            Text(
              'Vous pouvez aussi supprimer votre compte depuis le site du forum.',
              style: context.tt.bodyMedium,
            ),
            TextButton.icon(
              onPressed: () => openExternal(context, AppConfig.deleteAccountUrl),
              icon: const Icon(Icons.open_in_new_rounded),
              label: const Text('Ouvrir la page web de suppression'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.icon, required this.title, required this.text});
  final IconData icon;
  final String title;
  final String text;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.gn.bg2,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.gn.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: context.cs.primary, semanticLabel: ''),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(title, style: context.tt.titleSmall),
                  ),
                  const SizedBox(height: 2),
                  Text(text, style: context.tt.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
