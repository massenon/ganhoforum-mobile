import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/theme.dart';
import '../../core/config.dart';
import '../../core/providers.dart';
import '../../core/ui/widgets.dart';

/// Profil › Réglages : affichage, personnes bloquées, textes légaux,
/// suppression du compte et déconnexion.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final mode = ref.watch(themeModeProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Réglages')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 40),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text('Affichage', style: context.tt.titleSmall),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('Système'),
                      ),
                      ButtonSegment(value: ThemeMode.light, label: Text('Clair')),
                      ButtonSegment(value: ThemeMode.dark, label: Text('Nuit')),
                    ],
                    selected: {mode},
                    showSelectedIcon: false,
                    onSelectionChanged: (s) =>
                        ref.read(themeModeProvider.notifier).set(s.first),
                  ),
                ],
              ),
            ),
            if (auth.isAuthenticated) ...[
              const Divider(height: 28),
              SettingsTile(
                icon: Icons.block_rounded,
                label: 'Personnes bloquées',
                onTap: () => context.push('/settings/blocked'),
              ),
            ],
            const Divider(height: 28),
            SettingsTile(
              icon: Icons.description_outlined,
              label: 'Conditions d’utilisation',
              external: true,
              onTap: () =>
                  openExternal(context, '${AppConfig.siteBase}/terms_of_use'),
            ),
            SettingsTile(
              icon: Icons.privacy_tip_outlined,
              label: 'Politique de confidentialité',
              external: true,
              onTap: () =>
                  openExternal(context, '${AppConfig.siteBase}/privacy_policy'),
            ),
            SettingsTile(
              icon: Icons.cookie_outlined,
              label: 'Cookies',
              external: true,
              onTap: () =>
                  openExternal(context, '${AppConfig.siteBase}/cookies_policy'),
            ),
            if (auth.isAuthenticated) ...[
              const Divider(height: 28),
              SettingsTile(
                icon: Icons.person_remove_outlined,
                label: 'Supprimer mon compte',
                danger: true,
                onTap: () => context.push('/settings/delete'),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: context.gn.danger,
                      foregroundColor: Theme.of(context).colorScheme.onError,
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: () => _confirmLogout(context, ref),
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Se déconnecter'),
                  ),
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'GANXÔ Forum · version ${AppConfig.appVersion}',
                textAlign: TextAlign.center,
                style: context.tt.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Se déconnecter ?'),
        content: const Text(
          'Votre jeton de connexion sera révoqué et effacé de ce téléphone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(authProvider.notifier).logout();
  }
}

class SettingsTile extends StatelessWidget {
  const SettingsTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.external = false,
    this.danger = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool external;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? context.gn.danger : null;
    return ListTile(
      minTileHeight: 52,
      leading: Icon(icon, color: color),
      title: Text(
        label,
        style: context.tt.bodyLarge?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: Icon(
        external ? Icons.open_in_new_rounded : Icons.chevron_right_rounded,
        size: external ? 20 : 24,
        semanticLabel: external ? 'Ouvre le navigateur' : null,
      ),
      onTap: onTap,
    );
  }
}
