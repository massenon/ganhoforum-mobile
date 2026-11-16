import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/forum.dart';
import '../../core/network/api_exception.dart';
import '../../core/paged_loader.dart';
import '../../core/providers.dart';
import '../../core/ui/widgets.dart';
import '../feed/post_card.dart';
import '../moderation/moderation_state.dart';

/// Recherche (`GET search`) : publications ou personnes, 2 caractères minimum.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});
  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _q = TextEditingController();
  String _type = 'posts';
  String? _hint;
  PagedLoader<Post>? _posts;
  PagedLoader<ForumUser>? _people;
  String _lastQuery = '';

  @override
  void dispose() {
    _q.dispose();
    _posts?.dispose();
    _people?.dispose();
    super.dispose();
  }

  void _submit() {
    final q = _q.text.trim();
    if (q.length < 2) {
      setState(() => _hint = 'Saisissez au moins 2 caractères.');
      return;
    }
    FocusScope.of(context).unfocus();
    _hint = null;
    _lastQuery = q;
    _posts?.dispose();
    _people?.dispose();
    _posts = null;
    _people = null;
    final repo = ref.read(repositoryProvider);
    if (_type == 'posts') {
      _posts = PagedLoader<Post>((b) => repo.searchPosts(q, before: b))
        ..addListener(_rebuild)
        ..refresh();
    } else {
      _people = PagedLoader<ForumUser>((b) => repo.searchPeople(q, before: b))
        ..addListener(_rebuild)
        ..refresh();
    }
    setState(() {});
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rechercher')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                controller: _q,
                autofocus: true,
                textInputAction: TextInputAction.search,
                maxLength: 80,
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: 'Rechercher',
                  hintText: _type == 'posts'
                      ? 'Mots d’une publication'
                      : 'Nom ou pseudo',
                  counterText: '',
                  errorText: _hint,
                  suffixIcon: IconButton(
                    tooltip: 'Lancer la recherche',
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: const Icon(Icons.search_rounded),
                    onPressed: _submit,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Publications'),
                      selected: _type == 'posts',
                      showCheckmark: false,
                      onSelected: (_) {
                        setState(() => _type = 'posts');
                        if (_lastQuery.isNotEmpty) _submit();
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Personnes'),
                      selected: _type == 'people',
                      showCheckmark: false,
                      onSelected: (_) {
                        setState(() => _type = 'people');
                        if (_lastQuery.isNotEmpty) _submit();
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
            Expanded(child: _results(context)),
          ],
        ),
      ),
    );
  }

  Widget _results(BuildContext context) {
    final PagedLoader<dynamic>? l = _type == 'posts' ? _posts : _people;
    if (l == null) {
      return const EmptyState(
        icon: Icons.search_rounded,
        title: 'Cherchez une personne ou une publication',
        message: 'Saisissez au moins 2 caractères puis validez.',
      );
    }
    if (!l.loaded && l.error == null) return const LoadingBox();
    if (l.error != null) {
      return ErrorState(error: l.error!, onRetry: l.refresh);
    }
    final mod = ref.watch(moderationProvider);
    if (_type == 'posts') {
      final posts = mod.filter(_posts!.items);
      if (posts.isEmpty) return _none();
      return ListView(
        children: [
          for (final p in posts)
            PostCard(
              post: p,
              compact: true,
              onTap: () => context.push('/post/${p.id}'),
            ),
          _more(_posts!),
        ],
      );
    }
    final people = [
      for (final u in _people!.items)
        if (!mod.blockedUsers.contains(u.id)) u,
    ];
    if (people.isEmpty) return _none();
    return ListView(
      children: [
        for (final u in people)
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
              u.about.isNotEmpty ? '@${u.username} · ${u.about}' : '@${u.username}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () => context.push('/user/${u.id}'),
          ),
        _more(_people!),
      ],
    );
  }

  Widget _none() => EmptyState(
    icon: Icons.search_off_rounded,
    title: 'Aucun résultat',
    message: 'Essayez d’autres mots pour « $_lastQuery ».',
  );

  Widget _more(PagedLoader<dynamic> l) {
    if (l.loadingMore) {
      return const Padding(padding: EdgeInsets.all(18), child: LoadingBox());
    }
    if (!l.hasMore) return const SizedBox(height: 24);
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Center(
        child: Column(
          children: [
            if (l.moreError is ApiException)
              Text((l.moreError as ApiException).displayMessage),
            OutlinedButton(onPressed: l.more, child: const Text('Afficher plus')),
          ],
        ),
      ),
    );
  }
}
