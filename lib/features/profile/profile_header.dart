import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/models/forum.dart';
import '../../core/ui/widgets.dart';
import '../../core/util/format.dart';

/// Bannière, avatar, nom, présentation et compteurs d'un profil.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({super.key, required this.user});
  final ForumUser user;

  @override
  Widget build(BuildContext context) {
    final u = user;
    Widget stat(int n, String l) => Padding(
      padding: const EdgeInsets.only(right: 18),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: '$n ', style: context.tt.titleSmall),
            TextSpan(text: l, style: context.tt.bodySmall),
          ],
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: SizedBox(
            height: 76,
            width: double.infinity,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: GnPalette.spectrum),
              ),
              child: u.cover.isEmpty
                  ? null
                  : Image.network(
                      u.cover,
                      fit: BoxFit.cover,
                      cacheWidth: 900,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Transform.translate(
                offset: const Offset(0, -30),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: context.cs.surface,
                    shape: BoxShape.circle,
                  ),
                  child: GnAvatar(
                    name: u.displayName,
                    url: u.avatar,
                    id: u.id,
                    size: 76,
                  ),
                ),
              ),
              Transform.translate(
                offset: const Offset(0, -20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            u.displayName,
                            style: context.tt.headlineSmall,
                          ),
                        ),
                        if (u.verified) ...[
                          const SizedBox(width: 6),
                          Icon(
                            Icons.verified_rounded,
                            size: 20,
                            color: context.cs.primary,
                            semanticLabel: 'Compte vérifié',
                          ),
                        ],
                      ],
                    ),
                    Text('@${u.username}', style: context.tt.bodyMedium),
                    if (u.about.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(u.about, style: context.tt.bodyMedium),
                    ],
                    if (u.joinedAt != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Inscrit·e depuis le ${dateFr(u.joinedAt!)}',
                        style: context.tt.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      children: [
                        stat(
                          u.posts,
                          u.posts > 1 ? 'publications' : 'publication',
                        ),
                        stat(u.followers, u.followers > 1 ? 'abonnés' : 'abonné'),
                        stat(u.following, 'abonnements'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
