import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/models/forum.dart';
import '../../core/network/api_exception.dart';
import '../../core/paged_loader.dart';
import '../../core/providers.dart';
import '../../core/ui/widgets.dart';
import '../moderation/moderation_actions.dart';
import '../../core/util/format.dart';

/// Personnes bloquées (`GET me/blocks`) avec « Débloquer ».
class BlockedScreen extends ConsumerStatefulWidget {
  const BlockedScreen({super.key});
  @override
  ConsumerState<BlockedScreen> createState() => _BlockedScreenState();
}

class _BlockedScreenState extends ConsumerState<BlockedScreen> {
  late final PagedLoader<ForumUser> _l;

  @override
  void initState() {
    super.initState();
    _l = PagedLoader<ForumUser>(
      (before) => ref.read(repositoryProvider).blocks(before: before),
    )..addListener(() => mounted ? setState(() {}) : null);
    Future.microtask(_l.refresh);
  }

  @override
  void dispose() {
    _l.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Personnes bloquées')),
      body: SafeArea(child: _body(context)),
    );
  }

  Widget _body(BuildContext context) {
    if (!_l.loaded && _l.error == null) return const LoadingBox();
    if (_l.error != null) {
      return ErrorState(error: _l.error!, onRetry: _l.refresh);
    }
    return RefreshIndicator(
      onRefresh: _l.refresh,
      child: _l.items.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(
                  height: 360,
                  child: EmptyState(
                    icon: Icons.block_rounded,
                    title: 'Aucune personne bloquée',
                    message:
                        'Quand vous bloquez quelqu’un, cette personne apparaît ici et vous pouvez la débloquer.',
                  ),
                ),
              ],
            )
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Text(
                    'Vous ne voyez pas les contenus de ces personnes, et elles ne voient pas les vôtres.',
                    style: context.tt.bodyMedium,
                  ),
                ),
                for (final u in _l.items)
                  ListTile(
                    minTileHeight: 64,
                    leading: GnAvatar(
                      name: u.displayName,
                      url: u.avatar,
                      id: u.id,
                      size: 40,
                    ),
                    title: Text(u.displayName),
                    subtitle: Text(
                      '@${u.username}${u.blockedAt != null ? '\nBloqué·e le ${dateFr(u.blockedAt!)}' : ''}',
                    ),
                    trailing: OutlinedButton(
                      onPressed: () async {
                        final ok = await confirmUnblock(context, ref, u);
                        if (ok) _l.removeWhere((x) => x.id == u.id);
                      },
                      child: const Text('Débloquer'),
                    ),
                  ),
                if (_l.moreError is ApiException)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text((_l.moreError as ApiException).displayMessage),
                  ),
                if (_l.hasMore)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Center(
                      child: OutlinedButton(
                        onPressed: _l.loadingMore ? null : _l.more,
                        child: const Text('Afficher plus'),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
