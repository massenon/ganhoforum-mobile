import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/models/forum.dart';
import '../../core/providers.dart';
import '../../core/ui/widgets.dart';
import '../../core/util/format.dart';

final notificationsProvider = FutureProvider.autoDispose
    .family<PagedResult<NotificationItem>, String>((ref, type) {
      return ref.watch(repositoryProvider).notifications(type: type);
    });

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});
  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  String _type = 'notifs';

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(notificationsProvider(_type));
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Toutes'),
                    selected: _type == 'notifs',
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _type = 'notifs'),
                  ),
                  ChoiceChip(
                    label: const Text('Mentions'),
                    selected: _type == 'mentions',
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _type = 'mentions'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: list.when(
                loading: () => const LoadingBox(),
                error: (e, _) => ErrorState(
                  error: e,
                  onRetry: () => ref.invalidate(notificationsProvider(_type)),
                ),
                data: (p) => RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(notificationsProvider(_type));
                    await ref
                        .read(notificationsProvider(_type).future)
                        .then((_) {}, onError: (_) {});
                  },
                  child: p.items.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(
                              height: 360,
                              child: EmptyState(
                                icon: Icons.notifications_none_rounded,
                                title: 'Rien de nouveau',
                                message: 'Les réactions et réponses à vos publications apparaîtront ici.',
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: p.items.length,
                          separatorBuilder: (_, _) => const Divider(),
                          itemBuilder: (context, i) {
                            final n = p.items[i];
                            final canOpen =
                                n.entryId > 0 && n.subject != 'follow';
                            final unread = n.seen == false;
                            return ListTile(
                              minTileHeight: 64,
                              tileColor: unread ? context.gn.bg2 : null,
                              leading: GnAvatar(
                                name: n.actorName,
                                url: n.actorAvatar,
                                id: n.id,
                                size: 40,
                              ),
                              title: Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: n.actorName,
                                      style: context.tt.titleSmall,
                                    ),
                                    TextSpan(
                                      text: ' ${n.text}',
                                      style: unread
                                          ? const TextStyle(
                                              fontWeight: FontWeight.w700,
                                            )
                                          : null,
                                    ),
                                  ],
                                ),
                              ),
                              subtitle: Text(
                                '${relativeTime(n.createdAt)}${unread ? ' · non lue' : ''}',
                              ),
                              trailing: unread
                                  ? ExcludeSemantics(
                                      child: Container(
                                        width: 10,
                                        height: 10,
                                        decoration: BoxDecoration(
                                          color: context.cs.primary,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    )
                                  : null,
                              onTap: canOpen
                                  ? () => context.push('/post/${n.entryId}')
                                  : null,
                            );
                          },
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
