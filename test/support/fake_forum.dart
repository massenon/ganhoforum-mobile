import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:ganho_forum/core/models/forum.dart';
import 'package:ganho_forum/core/network/api_exception.dart';
import 'package:ganho_forum/core/providers.dart';
import 'package:ganho_forum/core/repository.dart';
import 'package:ganho_forum/core/storage/key_value_store.dart';

import 'fakes.dart';

Map<String, dynamic> postJson(
  int id, {
  String type = 'text',
  String text = 'Bonjour à toutes et à tous',
  int authorId = 10,
  String author = 'Lumière',
  bool mine = false,
  String? url = 'https://forum.ganho.app/thread/1',
  Map<String, dynamic>? poll,
  Map<String, dynamic>? link,
  List<Map<String, dynamic>> media = const [],
}) => {
  'id': id,
  'type': type,
  'text': text,
  'created_at': 1716459519,
  'author': {
    'id': authorId,
    'username': 'lumiere_s',
    'name': author,
    'avatar': '',
    'verified': false,
  },
  'likes': 2,
  'replies': 1,
  'reposts': 0,
  'liked': false,
  'mine': mine,
  'thread_id': null,
  'media': media,
  'poll': poll,
  'link': link,
  'url': url,
};

Post post(int id, {int authorId = 10, bool mine = false, String? url = 'https://forum.ganho.app/thread/1', String type = 'text', Map<String, dynamic>? poll}) =>
    Post.fromJson(postJson(id, authorId: authorId, mine: mine, url: url, type: type, poll: poll));

/// Dépôt factice : enregistre les appels de modération et de profil.
class FakeForumRepo extends ForumRepository {
  FakeForumRepo() : super(Harness((o) async => jsonBody(200, {})).client);

  final calls = <String>[];
  bool already = false;
  ApiException? reportError;
  ApiException? deleteError;
  List<Post> feedPosts = [];
  final tabsAsked = <String>[];
  List<StoryGroup> storyGroups = [];
  bool storiesEnabled = true;

  @override
  Future<bool> reportPost(int id, String reason, {String details = ''}) async {
    calls.add('reportPost:$id:$reason:$details');
    if (reportError != null) throw reportError!;
    return already;
  }

  @override
  Future<bool> reportUser(int id, String reason, {String details = ''}) async {
    calls.add('reportUser:$id:$reason:$details');
    if (reportError != null) throw reportError!;
    return already;
  }

  @override
  Future<void> blockUser(int id) async => calls.add('block:$id');

  @override
  Future<void> unblockUser(int id) async => calls.add('unblock:$id');

  @override
  Future<void> deleteAccount(String password) async {
    calls.add('delete:${password.length}');
    if (deleteError != null) throw deleteError!;
  }

  @override
  Future<PagedResult<Post>> feed({int? before, int limit = 20}) async =>
      PagedResult(feedPosts);

  @override
  Future<PagedResult<Post>> userPosts(
    int id, {
    String tab = 'posts',
    int? before,
    int limit = 20,
  }) async {
    tabsAsked.add(tab);
    return PagedResult([post(100 + tabsAsked.length, authorId: id)]);
  }

  List<NotificationItem> notifs = [];

  @override
  Future<PagedResult<NotificationItem>> notifications({
    String type = 'notifs',
    int? before,
  }) async => PagedResult(notifs);

  @override
  Future<StoriesResult> stories() async =>
      StoriesResult(storyGroups, enabled: storiesEnabled);
}

class FakeAuth extends AuthController {
  FakeAuth(this.initial);
  final AuthState initial;
  @override
  AuthState build() => initial;
}

const meUser = ForumUser(id: 1, username: 'usertest', name: 'User Test');

List<Override> baseOverrides(FakeForumRepo repo, {ForumUser? me = meUser}) => [
  keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
  repositoryProvider.overrideWithValue(repo),
  authProvider.overrideWith(
    () => FakeAuth(
      me == null
          ? const AuthState(status: AuthStatus.guest)
          : AuthState(status: AuthStatus.authenticated, user: me),
    ),
  ),
];
