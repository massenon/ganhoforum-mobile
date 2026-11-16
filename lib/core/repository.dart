import 'package:flutter/foundation.dart';

import 'config.dart';
import 'models/alert.dart';
import 'models/content.dart';
import 'models/forum.dart';
import 'network/api_client.dart';

class ServerStatus {
  const ServerStatus({this.maintenance = false, this.minAppVersion = '1.0.0'});
  final bool maintenance;
  final String minAppVersion;
}

class LoginResult {
  const LoginResult(this.token, this.expiresAt, this.user);
  final String token;
  final int? expiresAt;
  final ForumUser user;
}

/// Accès typé à l'API mobile v1.
class ForumRepository {
  ForumRepository(this.api);
  final ApiClient api;

  static String get platform =>
      defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';

  // --- Santé et appareil
  Future<ServerStatus> status() async {
    final r = await api.get('status', auth: false);
    final m = r.map;
    return ServerStatus(
      maintenance: m['maintenance'] == true,
      minAppVersion: '${m['min_app_version'] ?? '1.0.0'}',
    );
  }

  Future<void> registerDevice(String deviceId) async {
    await api.post(
      'devices',
      auth: false,
      body: {
        'device_id': deviceId,
        'platform': platform,
        'app_version': AppConfig.appVersion,
      },
    );
  }

  // --- Compte
  Future<LoginResult> login({
    required String identifier,
    required String password,
    required String deviceId,
  }) async {
    final r = await api.post(
      'auth/login',
      auth: false,
      body: {
        'identifier': identifier,
        'password': password,
        'device_id': deviceId,
        'platform': platform,
      },
    );
    final m = r.map;
    return LoginResult(
      '${m['token']}',
      m['expires_at'] is num ? (m['expires_at'] as num).toInt() : null,
      ForumUser.fromJson(Map<String, dynamic>.from(m['user'] as Map)),
    );
  }

  Future<void> logout() async {
    await api.post('auth/logout');
  }

  Future<ForumUser> me() async => ForumUser.fromJson((await api.get('me')).map);

  // --- Fil et publications
  Future<PagedResult<Post>> feed({int? before, int limit = 20}) async {
    final r = await api.get('feed', query: {'limit': limit, 'before': ?before});
    return _postPage(r);
  }

  Future<Post> post(int id) async =>
      Post.fromJson((await api.get('posts/$id')).map);

  Future<PagedResult<Post>> replies(
    int id, {
    int? before,
    int limit = 20,
  }) async {
    final r = await api.get(
      'posts/$id/replies',
      query: {'limit': limit, 'before': ?before},
    );
    return _postPage(r);
  }

  Future<Post> publish(
    String text, {
    int? threadId,
    required String idempotencyKey,
  }) async {
    final r = await api.post(
      'posts',
      idempotencyKey: idempotencyKey,
      body: {'text': text, 'thread_id': ?threadId},
    );
    return Post.fromJson(r.map);
  }

  Future<({bool liked, int likes})> toggleLike(int id) async {
    final r = await api.post('posts/$id/like');
    final m = r.map;
    return (
      liked: m['liked'] == true,
      likes: m['likes'] is num ? (m['likes'] as num).toInt() : 0,
    );
  }

  Future<PagedResult<NotificationItem>> notifications({
    String type = 'notifs',
    int? before,
  }) async {
    final r = await api.get(
      'notifications',
      query: {'type': type, 'before': ?before},
    );
    return PagedResult(
      [
        for (final e in r.list)
          if (e is Map) NotificationItem.fromJson(Map<String, dynamic>.from(e)),
      ],
      hasMore: r.meta['has_more'] == true,
      nextBefore: (r.meta['next_before'] as num?)?.toInt(),
    );
  }

  // --- Modération (exigences UGC) : signalement, blocage
  /// Signale une publication. Retourne `true` si elle l'était déjà.
  Future<bool> reportPost(int id, String reason, {String details = ''}) =>
      _report('posts/$id/report', reason, details);

  /// Signale un compte. Retourne `true` s'il l'était déjà.
  Future<bool> reportUser(int id, String reason, {String details = ''}) =>
      _report('users/$id/report', reason, details);

  Future<bool> _report(String path, String reason, String details) async {
    final d = details.trim();
    final r = await api.post(
      path,
      body: {'reason': reason, if (d.isNotEmpty) 'details': d},
    );
    return r.map['already_reported'] == true;
  }

  Future<void> blockUser(int id) async {
    await api.post('users/$id/block');
  }

  Future<void> unblockUser(int id) async {
    await api.delete('users/$id/block');
  }

  Future<PagedResult<ForumUser>> blocks({int? before, int limit = 30}) async {
    final r = await api.get(
      'me/blocks',
      query: {'limit': limit, 'before': ?before},
    );
    return PagedResult(
      [
        for (final e in r.list)
          if (e is Map) ForumUser.fromJson(Map<String, dynamic>.from(e)),
      ],
      hasMore: r.meta['has_more'] == true,
      nextBefore: (r.meta['next_before'] as num?)?.toInt(),
    );
  }

  /// Supprime le compte (mot de passe obligatoire). Lève 422 / 403 / 429.
  Future<void> deleteAccount(String password) async {
    await api.delete('me', body: {'password': password});
  }

  // --- Profils, stories, recherche
  Future<ForumUser> user(int id) async =>
      ForumUser.fromJson((await api.get('users/$id')).map);

  /// `tab` : `posts`, `media` ou `likes`. `before` = `next_before` renvoyé tel quel.
  Future<PagedResult<Post>> userPosts(
    int id, {
    String tab = 'posts',
    int? before,
    int limit = 20,
  }) async {
    final r = await api.get(
      'users/$id/posts',
      query: {'tab': tab, 'limit': limit, 'before': ?before},
    );
    return _postPage(r);
  }

  Future<StoriesResult> stories() async {
    final r = await api.get('stories');
    return StoriesResult.parse(r.data, r.meta);
  }

  Future<PagedResult<Post>> searchPosts(
    String q, {
    int? before,
    int limit = 15,
  }) async {
    final r = await api.get(
      'search',
      query: {'q': q, 'type': 'posts', 'limit': limit, 'before': ?before},
    );
    return _postPage(r);
  }

  Future<PagedResult<ForumUser>> searchPeople(
    String q, {
    int? before,
    int limit = 15,
  }) async {
    final r = await api.get(
      'search',
      query: {'q': q, 'type': 'people', 'limit': limit, 'before': ?before},
    );
    return PagedResult(
      [
        for (final e in r.list)
          if (e is Map) ForumUser.fromJson(Map<String, dynamic>.from(e)),
      ],
      hasMore: r.meta['has_more'] == true,
      nextBefore: (r.meta['next_before'] as num?)?.toInt(),
    );
  }

  PagedResult<Post> _postPage(ApiResponse r) => PagedResult(
    [
      for (final e in r.list)
        if (e is Map) Post.fromJson(Map<String, dynamic>.from(e)),
    ],
    hasMore: r.meta['has_more'] == true,
    nextBefore: (r.meta['next_before'] as num?)?.toInt(),
  );

  // --- Éducation et bandes dessinées (publics)
  Future<EduList> education({String category = ''}) async {
    final r = await api.get(
      'education',
      auth: false,
      query: {if (category.isNotEmpty) 'category': category},
    );
    final cats = <String, String>{};
    final c = r.meta['categories'];
    if (c is Map) c.forEach((k, v) => cats['$k'] = '$v');
    final fc = r.meta['featured_count'];
    final items = [
      for (final e in r.list)
        if (e is Map) EduSummary.fromJson(Map<String, dynamic>.from(e)),
    ];
    return EduList(
      items,
      cats,
      featuredCount: fc is num ? fc.toInt() : items.where((e) => e.featured).length,
    );
  }

  Future<EduDetail> educationDetail(String slug) async =>
      EduDetail.fromJson((await api.get('education/$slug', auth: false)).map);

  Future<List<ComicSummary>> comics() async {
    final r = await api.get('comics', auth: false);
    return [
      for (final e in r.list)
        if (e is Map) ComicSummary.fromJson(Map<String, dynamic>.from(e)),
    ];
  }

  Future<ComicDetail> comicDetail(String slug) async =>
      ComicDetail.fromJson((await api.get('comics/$slug', auth: false)).map);

  // --- Alertes VBG (compte non requis ; X-Device-Id ajouté par le client)
  Future<AlertConfig> alertConfig() async =>
      AlertConfig.fromJson((await api.get('alerts/config', auth: false)).map);

  Future<List<AlertSummary>> alerts() async {
    final r = await api.get('alerts');
    return [
      for (final e in r.list)
        if (e is Map) AlertSummary.fromJson(Map<String, dynamic>.from(e)),
    ];
  }

  /// Retourne le numéro de suivi.
  Future<String> createAlert(
    Map<String, dynamic> body, {
    required String idempotencyKey,
  }) async {
    final r = await api.post(
      'alerts',
      body: body,
      idempotencyKey: idempotencyKey,
    );
    return '${r.map['ticket'] ?? ''}';
  }

  Future<AlertThread> alertThread(String ticket) async => AlertThread.fromJson(
    (await api.get('alerts/${Uri.encodeComponent(ticket)}/messages')).map,
  );

  Future<void> replyAlert(
    String ticket,
    String comment, {
    required String idempotencyKey,
  }) async {
    await api.post(
      'alerts/${Uri.encodeComponent(ticket)}/messages',
      body: {'comment': comment},
      idempotencyKey: idempotencyKey,
    );
  }
}
