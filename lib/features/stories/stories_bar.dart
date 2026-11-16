import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/models/forum.dart';
import '../../core/ui/widgets.dart';
import '../feed/feed_controller.dart';
import '../moderation/moderation_state.dart';
import 'story_viewer.dart';

/// Bandeau de pastilles de stories en haut du fil (lecture seule).
/// Vide (aucune hauteur) si les stories sont désactivées ou s'il n'y en a pas.
class StoriesBar extends ConsumerWidget {
  const StoriesBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(storiesProvider);
    final blocked = ref.watch(moderationProvider).blockedUsers;
    return data.maybeWhen(
      data: (r) {
        final groups = [
          for (final g in r.groups)
            if (!blocked.contains(g.user.id)) g,
        ];
        if (!r.enabled || groups.isEmpty) return const SizedBox.shrink();
        return StoriesStrip(groups: groups);
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class StoriesStrip extends StatelessWidget {
  const StoriesStrip({super.key, required this.groups});
  final List<StoryGroup> groups;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.gn.border)),
      ),
      child: SizedBox(
        height: 104,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          itemCount: groups.length,
          itemBuilder: (context, i) {
            final g = groups[i];
            final name = g.isMe ? 'Votre story' : g.user.displayName;
            return Semantics(
              button: true,
              label:
                  'Story de ${g.isMe ? 'vous' : g.user.displayName}, ${g.items.length > 1 ? '${g.items.length} éléments' : '1 élément'}'
                  '${g.hasUnseen ? ', non vue' : ''}',
              excludeSemantics: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => openStoryViewer(context, groups, i),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 72, minHeight: 88),
                  child: SizedBox(
                    width: 76,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: g.hasUnseen
                                ? const LinearGradient(
                                    colors: GnPalette.spectrum,
                                  )
                                : null,
                            border: g.hasUnseen
                                ? null
                                : Border.all(
                                    color: context.gn.border2,
                                    width: 2,
                                  ),
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: context.cs.surface,
                              shape: BoxShape.circle,
                            ),
                            child: GnAvatar(
                              name: g.user.displayName,
                              url: g.user.avatar,
                              id: g.user.id,
                              size: 50,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.tt.labelSmall?.copyWith(
                            color: context.cs.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
