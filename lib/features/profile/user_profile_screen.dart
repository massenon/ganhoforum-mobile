import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/models/forum.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/ui/widgets.dart';
import '../moderation/moderation_actions.dart';
import 'profile_header.dart';
import 'profile_tabs.dart';

/// Profil public (`GET users/{id}`) : en-tête, menu « ⋯ » (signaler, bloquer),
/// onglets Publications / Médias / J'aime. 404 = inconnu, privé ou bloqué
/// (l'API ne fait aucune différence).
class UserProfileScreen extends ConsumerStatefulWidget {
  const UserProfileScreen({super.key, required this.userId});
  final int userId;

  @override
  ConsumerState<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends ConsumerState<UserProfileScreen> {
  ForumUser? _user;
  ApiException? _error;
  bool _loading = true;
  bool _blockedHere = false;
  int _gen = 0;
  final _tabsKey = GlobalKey<ProfileTabsViewState>();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final gen = ++_gen;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final u = await ref.read(repositoryProvider).user(widget.userId);
      if (!mounted || gen != _gen) return;
      setState(() {
        _user = u;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || gen != _gen) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  Future<void> _unblock() async {
    final u = _user;
    if (u == null) return;
    final ok = await confirmUnblock(context, ref, u);
    if (ok && mounted) {
      setState(() => _blockedHere = false);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = _user;
    final canModerate = u != null && !u.isMe && !_blockedHere;
    return Scaffold(
      appBar: AppBar(
        title: Text(u?.displayName ?? 'Profil'),
        actions: [
          if (canModerate)
            IconButton(
              tooltip: 'Plus d’options pour le profil de ${u.displayName}',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: const Icon(Icons.more_horiz_rounded),
              onPressed: () => showProfileMenu(
                context,
                ref,
                u,
                onBlocked: () => setState(() => _blockedHere = true),
              ),
            ),
        ],
      ),
      body: SafeArea(child: _body(context)),
    );
  }

  Widget _body(BuildContext context) {
    if (_loading && _user == null) return const LoadingBox();
    final e = _error;
    if (e != null && _user == null) {
      if (e.status == 404) {
        return const EmptyState(
          icon: Icons.person_off_outlined,
          title: 'Profil indisponible',
          message:
              'Ce profil n’existe pas, est privé, ou vous ne pouvez pas le consulter.',
        );
      }
      return ErrorState(error: e, onRetry: _load);
    }
    final u = _user!;
    if (_blockedHere) {
      return ListView(
        children: [
          ProfileHeader(user: u),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.gn.bg2,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.gn.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      'Vous avez bloqué ${u.displayName}.',
                      style: context.tt.titleSmall,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ses publications ne s’affichent plus pour vous.',
                    style: context.tt.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _unblock,
                    child: const Text('Débloquer'),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    return RefreshIndicator(
      onRefresh: () async {
        await _load();
        await _tabsKey.currentState?.refresh();
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          ProfileHeader(user: u),
          ProfileTabsView(key: _tabsKey, userId: u.id, tabs: u.tabs),
        ],
      ),
    );
  }
}
