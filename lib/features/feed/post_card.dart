import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/models/forum.dart';
import '../../core/share.dart';
import '../../core/util/format.dart';
import '../../core/ui/widgets.dart';
import '../moderation/moderation_actions.dart';

/// Libellé français d'un type de publication (filtres du fil, accessibilité).
String postTypeLabel(String type) => switch (type) {
  'image' => 'Images',
  'video' => 'Vidéos',
  'gif' => 'GIF',
  'audio' => 'Audio',
  'poll' => 'Sondages',
  _ => 'Texte',
};

/// Carte de publication : texte, médias (image, vidéo, audio), lien enrichi,
/// sondage en lecture seule. Actions : j'aime, répondre, partager (si `url`),
/// menu « ⋯ » (signaler, bloquer, copier le lien).
class PostCard extends ConsumerWidget {
  const PostCard({
    super.key,
    required this.post,
    this.onTap,
    this.onLike,
    this.compact = false,
    this.openAuthor = true,
  });
  final Post post;
  final VoidCallback? onTap;
  final VoidCallback? onLike;
  final bool compact;

  /// Toucher l'auteur ouvre son profil (désactivé sur le profil lui-même).
  final bool openAuthor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = post;
    final summary =
        '${p.author.displayName}, ${relativeTime(p.createdAt)} : ${p.text}';
    final showMenu = p.canShare || !isOwnPost(ref, p);
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.gn.border)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 4, 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                button: openAuthor,
                label: openAuthor
                    ? 'Voir le profil de ${p.author.displayName}'
                    : null,
                excludeSemantics: openAuthor,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: openAuthor && p.author.id > 0
                      ? () => context.push('/user/${p.author.id}')
                      : null,
                  child: GnAvatar(
                    name: p.author.displayName,
                    url: p.author.avatar,
                    id: p.author.id,
                    size: 42,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Semantics(
                            label: summary,
                            excludeSemantics: true,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(
                                    right: 8,
                                    top: 2,
                                  ),
                                  child: Wrap(
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 6,
                                    children: [
                                      Text(
                                        p.author.displayName,
                                        style: context.tt.titleSmall,
                                      ),
                                      if (p.author.verified)
                                        Icon(
                                          Icons.verified_rounded,
                                          size: 16,
                                          color: context.cs.primary,
                                        ),
                                      Text(
                                        '@${p.author.username}',
                                        style: context.tt.bodySmall,
                                      ),
                                      Text(
                                        '· ${relativeTime(p.createdAt)}',
                                        style: context.tt.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                if (p.text.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: Text(
                                      p.text,
                                      style: context.tt.bodyMedium,
                                      maxLines: compact ? 8 : null,
                                      overflow: compact
                                          ? TextOverflow.ellipsis
                                          : null,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        if (showMenu)
                          IconButton(
                            tooltip:
                                'Plus d’options pour la publication de ${p.author.displayName}',
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            icon: const Icon(Icons.more_horiz_rounded),
                            onPressed: () => showPostMenu(context, ref, p),
                          ),
                      ],
                    ),
                    PostMediaBlock(post: p),
                    if (p.poll != null) PollView(poll: p.poll!),
                    if (p.link != null) LinkPreview(link: p.link!),
                    Row(
                      children: [
                        _Action(
                          icon: p.liked
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: p.liked ? context.gn.danger : null,
                          label: p.liked
                              ? 'Retirer mon j’aime, ${plural(p.likes, 'j’aime', 'j’aime')}'
                              : 'J’aime, ${plural(p.likes, 'j’aime', 'j’aime')}',
                          text: '${p.likes}',
                          onTap: onLike,
                        ),
                        const SizedBox(width: 2),
                        _Action(
                          icon: Icons.chat_bubble_outline_rounded,
                          label: 'Répondre, ${plural(p.replies, 'réponse')}',
                          text: '${p.replies}',
                          onTap: onTap,
                        ),
                        if (p.canShare) ...[
                          const SizedBox(width: 2),
                          _Action(
                            icon: Icons.share_outlined,
                            label: 'Partager le lien de la publication',
                            text: 'Partager',
                            onTap: () => sharePost(context, p),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Médias d'une publication : images (mémoire cache d'images de Flutter),
/// vidéos (affiche `poster_url`, lecture dans le navigateur), audio.
class PostMediaBlock extends StatelessWidget {
  const PostMediaBlock({super.key, required this.post});
  final Post post;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (final m in post.media) {
      if (m.isImage) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(top: 8, right: 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.network(
                m.url,
                fit: BoxFit.cover,
                width: double.infinity,
                height: 200,
                cacheWidth: 900,
                semanticLabel: m.type == 'gif'
                    ? 'GIF joint à la publication'
                    : 'Image jointe à la publication',
                errorBuilder: (_, _, _) => Container(
                  height: 80,
                  alignment: Alignment.center,
                  color: context.gn.chip,
                  child: const Text('Image indisponible'),
                ),
                loadingBuilder: (c, child, p) => p == null
                    ? child
                    : Container(height: 200, color: context.gn.chip),
              ),
            ),
          ),
        );
      } else if (m.isVideo) {
        children.add(_VideoTile(media: m));
      } else if (m.isAudio) {
        children.add(_AudioTile(media: m));
      }
    }
    if (children.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: children);
  }
}

class _VideoTile extends StatelessWidget {
  const _VideoTile({required this.media});
  final PostMedia media;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, right: 12),
      child: Semantics(
        button: true,
        label: 'Vidéo jointe. Ouvrir la vidéo dans le navigateur',
        excludeSemantics: true,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: () => openExternal(context, media.url),
            child: SizedBox(
              height: 200,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (media.posterUrl.isNotEmpty)
                    Image.network(
                      media.posterUrl,
                      fit: BoxFit.cover,
                      cacheWidth: 900,
                      errorBuilder: (_, _, _) =>
                          Container(color: GnPalette.ink2),
                    )
                  else
                    Container(color: GnPalette.ink2),
                  Center(
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 36,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AudioTile extends StatelessWidget {
  const _AudioTile({required this.media});
  final PostMedia media;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, right: 12),
      child: OutlinedButton.icon(
        onPressed: () => openExternal(context, media.url),
        icon: const Icon(Icons.graphic_eq_rounded),
        label: const Text('Écouter le message audio'),
      ),
    );
  }
}

/// Sondage en lecture seule (voter n'est pas dans l'API).
class PollView extends StatelessWidget {
  const PollView({super.key, required this.poll});
  final Poll poll;

  @override
  Widget build(BuildContext context) {
    final votes = plural(poll.total, 'vote');
    return Padding(
      padding: const EdgeInsets.only(top: 8, right: 12),
      child: Semantics(
        container: true,
        label:
            'Sondage, $votes. ${[for (final o in poll.options) '${o.option} : ${o.percentage} %'].join('. ')}.',
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: context.gn.bg2,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.gn.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final o in poll.options)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(o.option, style: context.tt.bodyMedium),
                          ),
                          Text(
                            '${o.percentage} %',
                            style: context.tt.labelMedium,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: (o.percentage.clamp(0, 100)) / 100,
                          minHeight: 8,
                          backgroundColor: context.gn.chip,
                        ),
                      ),
                    ],
                  ),
                ),
              Text(
                '$votes · Pour voter, ouvrez le forum sur le web.',
                style: context.tt.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lien enrichi (titre, description, image).
class LinkPreview extends StatelessWidget {
  const LinkPreview({super.key, required this.link});
  final PostLink link;

  @override
  Widget build(BuildContext context) {
    final host = Uri.tryParse(link.url)?.host ?? link.url;
    return Padding(
      padding: const EdgeInsets.only(top: 8, right: 12),
      child: Semantics(
        button: true,
        label:
            'Lien : ${link.title.isEmpty ? host : link.title}. Ouvrir dans le navigateur',
        excludeSemantics: true,
        child: Material(
          color: context.gn.bg2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: context.gn.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => openExternal(context, link.url),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (link.imageUrl.isNotEmpty)
                  SizedBox(
                    height: 130,
                    width: double.infinity,
                    child: Image.network(
                      link.imageUrl,
                      fit: BoxFit.cover,
                      cacheWidth: 900,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(host, style: context.tt.labelSmall),
                      if (link.title.isNotEmpty)
                        Text(
                          link.title,
                          style: context.tt.titleSmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      if (link.description.isNotEmpty)
                        Text(
                          link.description,
                          style: context.tt.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.label,
    required this.text,
    this.onTap,
    this.color,
  });
  final IconData icon;
  final String label;
  final String text;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.gn.muted;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 22, color: c),
                const SizedBox(width: 5),
                Text(text, style: context.tt.labelMedium?.copyWith(color: c)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
