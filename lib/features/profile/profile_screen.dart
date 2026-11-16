import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/providers.dart';
import '../../core/ui/widgets.dart';
import 'profile_header.dart';
import 'profile_tabs.dart';

/// Onglet Profil : en-tête, raccourcis (notifications, alertes, réglages) et,
/// pour une personne connectée, ses onglets Publications / Médias / J'aime.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _tabsKey = GlobalKey<ProfileTabsViewState>();

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final u = auth.user;
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          const RainbowRule(),
          GnHeader(
            title: auth.isAuthenticated ? (u?.displayName ?? 'Profil') : 'Profil',
            actions: [
              IconButton(
                tooltip: 'Réglages',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => context.push('/settings'),
              ),
            ],
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                if (auth.isAuthenticated) {
                  await ref.read(authProvider.notifier).refreshProfile();
                  await _tabsKey.currentState?.refresh();
                }
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 110),
                children: [
                  if (auth.isAuthenticated && u != null) ...[
                    ProfileHeader(user: u),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => context.push('/notifications'),
                            icon: const Icon(Icons.notifications_none_rounded),
                            label: const Text('Notifications'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => context.push('/alerts'),
                            icon: const Icon(Icons.inbox_outlined),
                            label: const Text('Mes alertes'),
                          ),
                        ],
                      ),
                    ),
                    ProfileTabsView(key: _tabsKey, userId: u.id, tabs: u.tabs),
                  ] else ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: context.gn.bg2,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: context.gn.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Vous n’êtes pas connecté·e',
                              style: context.tt.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Connectez-vous pour publier, répondre et suivre vos notifications.',
                              style: context.tt.bodyMedium,
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: () => context.go('/login'),
                              child: const Text('Se connecter'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    ListTile(
                      minTileHeight: 52,
                      leading: const Icon(Icons.inbox_outlined),
                      title: Text(
                        'Mes alertes',
                        style: context.tt.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/alerts'),
                    ),
                    ListTile(
                      minTileHeight: 52,
                      leading: const Icon(Icons.settings_outlined),
                      title: Text(
                        'Réglages',
                        style: context.tt.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/settings'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
