import '../config.dart';

int _int(Object? v, [int d = 0]) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse('$v') ?? d;
}

String _str(Object? v) => v == null ? '' : '$v';

DateTime? _time(Object? ts) =>
    ts is num ? DateTime.fromMillisecondsSinceEpoch(ts.toInt() * 1000) : null;

/// Auteur d'une publication, profil minimal ou profil public (`GET users/{id}`).
class ForumUser {
  const ForumUser({
    required this.id,
    required this.username,
    required this.name,
    this.avatar = '',
    this.verified = false,
    this.about = '',
    this.posts = 0,
    this.followers = 0,
    this.following = 0,
    this.spaces = const [],
    this.cover = '',
    this.joinedAt,
    this.isMe = false,
    this.isFollowing = false,
    this.followsMe = false,
    this.tabs = const [],
    this.blockedAt,
  });

  final int id;
  final String username;
  final String name;
  final String avatar;
  final bool verified;
  final String about;
  final int posts;
  final int followers;
  final int following;
  final List<String> spaces;

  /// Profil public : image de couverture, date d'inscription, relations.
  final String cover;
  final DateTime? joinedAt;
  final bool isMe;
  final bool isFollowing;
  final bool followsMe;

  /// Onglets proposés par le serveur (`posts`, `media`, `likes`).
  final List<String> tabs;

  /// Liste de blocages : date du blocage.
  final DateTime? blockedAt;

  String get displayName => name.isNotEmpty ? name : username;
  bool get isAdmin => spaces.contains('admin');

  factory ForumUser.fromJson(Map<String, dynamic> j) {
    final counts = j['counts'] is Map ? j['counts'] as Map : const {};
    return ForumUser(
      id: _int(j['id']),
      username: _str(j['username']),
      name: _str(j['name']),
      avatar: AppConfig.resolveUrl(_str(j['avatar'])),
      verified: j['verified'] == true,
      about: _str(j['about']),
      posts: _int(counts['posts']),
      followers: _int(counts['followers']),
      following: _int(counts['following']),
      spaces: j['spaces'] is List
          ? (j['spaces'] as List).map((e) => '$e').toList()
          : const [],
      cover: AppConfig.resolveUrl(_str(j['cover'])),
      joinedAt: _time(j['joined_at']),
      isMe: j['is_me'] == true,
      isFollowing: j['is_following'] == true,
      followsMe: j['follows_me'] == true,
      tabs: j['tabs'] is List
          ? (j['tabs'] as List).map((e) => '$e').toList()
          : const [],
      blockedAt: _time(j['blocked_at']),
    );
  }
}

class PostMedia {
  const PostMedia(this.type, this.url, {this.posterUrl = ''});
  final String type;
  final String url;

  /// Image d'aperçu d'une vidéo (`poster_url`).
  final String posterUrl;

  bool get isImage =>
      type.startsWith('image') || type == 'photos' || type == 'gif';
  bool get isVideo => type.startsWith('video');
  bool get isAudio => type.startsWith('audio');
}

class PollOption {
  const PollOption(this.option, this.votes, this.percentage);
  final String option;
  final int votes;
  final int percentage;
}

/// Sondage en lecture seule (voter n'est pas dans l'API).
class Poll {
  const Poll({this.total = 0, this.hasVoted = false, this.options = const []});
  final int total;
  final bool hasVoted;
  final List<PollOption> options;

  static Poll? tryParse(Object? o) {
    if (o is! Map) return null;
    final opts = o['options'] is List
        ? [
            for (final x in o['options'] as List)
              if (x is Map)
                PollOption(
                  _str(x['option']),
                  _int(x['votes']),
                  _int(x['percentage']),
                ),
          ]
        : <PollOption>[];
    return Poll(
      total: _int(o['total']),
      hasVoted: o['has_voted'] == true,
      options: opts,
    );
  }
}

class PostLink {
  const PostLink({
    required this.url,
    this.title = '',
    this.description = '',
    this.imageUrl = '',
  });
  final String url;
  final String title;
  final String description;
  final String imageUrl;

  static PostLink? tryParse(Object? o) {
    if (o is! Map || _str(o['url']).isEmpty) return null;
    return PostLink(
      url: _str(o['url']),
      title: _str(o['title']),
      description: _str(o['description']),
      imageUrl: AppConfig.resolveUrl(_str(o['image_url'])),
    );
  }
}

/// Types de publication distingués par le web.
const postTypes = ['text', 'image', 'video', 'gif', 'audio', 'poll'];

class Post {
  const Post({
    required this.id,
    required this.text,
    required this.author,
    required this.createdAt,
    this.type = 'text',
    this.likes = 0,
    this.replies = 0,
    this.reposts = 0,
    this.liked = false,
    this.mine = false,
    this.threadId,
    this.media = const [],
    this.poll,
    this.link,
    this.url,
  });

  final int id;
  final String type;
  final String text;
  final ForumUser author;
  final DateTime? createdAt;
  final int likes;
  final int replies;
  final int reposts;
  final bool liked;
  final bool mine;
  final int? threadId;
  final List<PostMedia> media;
  final Poll? poll;
  final PostLink? link;

  /// Adresse publique canonique ; `null` si la publication n'est pas publique :
  /// aucun partage n'est alors proposé.
  final String? url;

  bool get canShare => url != null && url!.isNotEmpty;

  Post copyWith({int? likes, bool? liked, int? replies}) => Post(
    id: id,
    type: type,
    text: text,
    author: author,
    createdAt: createdAt,
    likes: likes ?? this.likes,
    replies: replies ?? this.replies,
    reposts: reposts,
    liked: liked ?? this.liked,
    mine: mine,
    threadId: threadId,
    media: media,
    poll: poll,
    link: link,
    url: url,
  );

  factory Post.fromJson(Map<String, dynamic> j) {
    final rawUrl = _str(j['url']);
    final th = j['thread_id'];
    return Post(
      id: _int(j['id']),
      type: _str(j['type']).isEmpty ? 'text' : _str(j['type']),
      text: _str(j['text']),
      author: ForumUser.fromJson(
        j['author'] is Map
            ? Map<String, dynamic>.from(j['author'] as Map)
            : <String, dynamic>{},
      ),
      createdAt: _time(j['created_at']),
      likes: _int(j['likes']),
      replies: _int(j['replies']),
      reposts: _int(j['reposts']),
      liked: j['liked'] == true,
      mine: j['mine'] == true,
      threadId: th == null ? null : _int(th),
      media: j['media'] is List
          ? [
              for (final m in j['media'] as List)
                if (m is Map && _str(m['url']).isNotEmpty)
                  PostMedia(
                    _str(m['type']),
                    AppConfig.resolveUrl(_str(m['url'])),
                    posterUrl: AppConfig.resolveUrl(_str(m['poster_url'])),
                  ),
            ]
          : const [],
      poll: Poll.tryParse(j['poll']),
      link: PostLink.tryParse(j['link']),
      url: rawUrl.isEmpty ? null : rawUrl,
    );
  }
}

class StoryItem {
  const StoryItem({
    required this.id,
    required this.type,
    required this.mediaUrl,
    this.text = '',
    this.expiresAt,
    this.seen = false,
  });
  final String id;
  final String type;
  final String mediaUrl;
  final String text;
  final DateTime? expiresAt;
  final bool seen;

  bool get isVideo => type == 'video';
}

class StoryGroup {
  const StoryGroup({
    required this.user,
    required this.items,
    this.isMe = false,
    this.hasUnseen = false,
  });
  final ForumUser user;
  final List<StoryItem> items;
  final bool isMe;
  final bool hasUnseen;
}

class StoriesResult {
  const StoriesResult(this.groups, {this.enabled = true});
  final List<StoryGroup> groups;
  final bool enabled;

  static StoriesResult parse(Object? data, Map<String, dynamic> meta) {
    final groups = <StoryGroup>[];
    if (data is List) {
      for (final g in data) {
        if (g is! Map) continue;
        final items = <StoryItem>[
          if (g['items'] is List)
            for (final i in g['items'] as List)
              if (i is Map && _str(i['media_url']).isNotEmpty)
                StoryItem(
                  id: _str(i['id']),
                  type: _str(i['type']),
                  mediaUrl: AppConfig.resolveUrl(_str(i['media_url'])),
                  text: _str(i['text']),
                  expiresAt: _time(i['expires_at']),
                  seen: i['seen'] == true,
                ),
        ];
        if (items.isEmpty) continue;
        groups.add(
          StoryGroup(
            user: ForumUser.fromJson(
              g['user'] is Map
                  ? Map<String, dynamic>.from(g['user'] as Map)
                  : <String, dynamic>{},
            ),
            items: items,
            isMe: g['is_me'] == true,
            hasUnseen: g['has_unseen'] == true,
          ),
        );
      }
    }
    return StoriesResult(groups, enabled: meta['enabled'] != false);
  }
}

class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.subject,
    required this.entryId,
    required this.createdAt,
    required this.seen,
    required this.actorName,
    required this.actorAvatar,
  });

  final int id;
  final String subject;
  final int entryId;
  final DateTime? createdAt;
  final bool? seen;
  final String actorName;
  final String actorAvatar;

  /// Phrase française selon le sujet de la notification.
  String get text {
    switch (subject) {
      case 'like':
        return 'a aimé votre publication';
      case 'reply':
        return 'a répondu à votre publication';
      case 'mention':
        return 'vous a mentionné·e';
      case 'follow':
        return 'vous suit maintenant';
      case 'repost':
        return 'a partagé votre publication';
      default:
        return 'a une nouvelle activité pour vous';
    }
  }

  factory NotificationItem.fromJson(Map<String, dynamic> j) {
    final a = j['actor'] is Map ? j['actor'] as Map : const {};
    final ts = j['created_at'];
    final name = _str(a['name']).isNotEmpty
        ? _str(a['name'])
        : _str(a['username']);
    return NotificationItem(
      id: _int(j['id']),
      subject: _str(j['subject']),
      entryId: _int(j['entry_id']),
      createdAt: ts is num
          ? DateTime.fromMillisecondsSinceEpoch(ts.toInt() * 1000)
          : null,
      seen: j['seen'] is bool ? j['seen'] as bool : null,
      actorName: name.isEmpty ? 'Quelqu’un' : name,
      actorAvatar: AppConfig.resolveUrl(_str(a['avatar'])),
    );
  }
}

/// Page de résultats avec pagination par curseur (`before`).
class PagedResult<T> {
  const PagedResult(this.items, {this.hasMore = false, this.nextBefore});
  final List<T> items;
  final bool hasMore;
  final int? nextBefore;
}
