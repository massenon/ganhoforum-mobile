import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/forum.dart';

/// Contenus à retirer immédiatement de toutes les listes en mémoire
/// (publications signalées, personnes bloquées pendant la session).
class ModerationState {
  const ModerationState({
    this.hiddenPosts = const {},
    this.blockedUsers = const {},
  });
  final Set<int> hiddenPosts;
  final Set<int> blockedUsers;

  bool hides(Post p) =>
      hiddenPosts.contains(p.id) ||
      (p.author.id != 0 && blockedUsers.contains(p.author.id));

  /// Retire d'une liste ce qui est masqué.
  List<Post> filter(Iterable<Post> posts) => [
    for (final p in posts)
      if (!hides(p)) p,
  ];
}

class ModerationController extends Notifier<ModerationState> {
  @override
  ModerationState build() => const ModerationState();

  void hidePost(int id) => state = ModerationState(
    hiddenPosts: {...state.hiddenPosts, id},
    blockedUsers: state.blockedUsers,
  );

  void blockUser(int id) => state = ModerationState(
    hiddenPosts: state.hiddenPosts,
    blockedUsers: {...state.blockedUsers, id},
  );

  void unblockUser(int id) => state = ModerationState(
    hiddenPosts: state.hiddenPosts,
    blockedUsers: {...state.blockedUsers}..remove(id),
  );

  void reset() => state = const ModerationState();
}

final moderationProvider =
    NotifierProvider<ModerationController, ModerationState>(
      ModerationController.new,
    );
