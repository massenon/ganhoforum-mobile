import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/models/forum.dart';
import '../../core/models/report.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/share.dart';
import '../../core/ui/widgets.dart';
import '../feed/feed_controller.dart';
import 'moderation_state.dart';

/// Cible d'un signalement : une publication ou un compte.
class ReportTarget {
  const ReportTarget.post(Post this.post) : user = null;
  const ReportTarget.user(ForumUser this.user) : post = null;
  final Post? post;
  final ForumUser? user;

  bool get isPost => post != null;
  String get who => isPost ? post!.author.displayName : user!.displayName;
}

/// Vrai si la publication est celle de la personne connectée.
bool isOwnPost(WidgetRef ref, Post p) {
  final me = ref.read(authProvider).user;
  return p.mine || (me != null && me.id == p.author.id);
}

/// Feuille « ⋯ » d'une publication : copier le lien, signaler, bloquer.
/// Aucune action de modération sur sa propre publication.
Future<void> showPostMenu(BuildContext context, WidgetRef ref, Post p) {
  final own = isOwnPost(ref, p);
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (c) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Semantics(
              header: true,
              child: Text('Options de la publication', style: c.tt.titleMedium),
            ),
          ),
          if (p.canShare)
            _MenuTile(
              icon: Icons.link_rounded,
              label: 'Copier le lien',
              onTap: () {
                Navigator.pop(c);
                copyLink(context, p.url!);
              },
            ),
          if (!own) ...[
            _MenuTile(
              icon: Icons.flag_outlined,
              label: 'Signaler cette publication',
              onTap: () {
                Navigator.pop(c);
                showReportSheet(context, ReportTarget.post(p));
              },
            ),
            _MenuTile(
              icon: Icons.block_rounded,
              label: 'Bloquer ${p.author.displayName}',
              danger: true,
              onTap: () {
                Navigator.pop(c);
                confirmBlock(context, ref, p.author);
              },
            ),
          ],
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

/// Feuille « ⋯ » d'un profil : signaler, bloquer. Jamais sur son propre profil.
Future<void> showProfileMenu(
  BuildContext context,
  WidgetRef ref,
  ForumUser u, {
  VoidCallback? onBlocked,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Semantics(
              header: true,
              child: Text('Options du profil', style: c.tt.titleMedium),
            ),
          ),
          _MenuTile(
            icon: Icons.flag_outlined,
            label: 'Signaler ce profil',
            onTap: () {
              Navigator.pop(c);
              showReportSheet(context, ReportTarget.user(u));
            },
          ),
          _MenuTile(
            icon: Icons.block_rounded,
            label: 'Bloquer ${u.displayName}',
            danger: true,
            onTap: () async {
              Navigator.pop(c);
              final ok = await confirmBlock(context, ref, u);
              if (ok) onBlocked?.call();
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;
  @override
  Widget build(BuildContext context) {
    final color = danger ? context.gn.danger : null;
    return ListTile(
      minTileHeight: 56,
      leading: Icon(icon, color: color),
      title: Text(
        label,
        style: context.tt.bodyLarge?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
      onTap: onTap,
    );
  }
}

/// Confirmation puis `POST users/{id}/block`. Retourne `true` si bloqué.
Future<bool> confirmBlock(
  BuildContext context,
  WidgetRef ref,
  ForumUser u,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text('Bloquer ${u.displayName} ?'),
      content: const Text(
        'Vous ne verrez plus ses publications, ses réponses ni son profil, et '
        'cette personne ne verra plus les vôtres. Vos abonnements entre vous '
        'sont retirés. Elle n’est pas prévenue. Vous pourrez la débloquer dans '
        'Profil › Réglages › Personnes bloquées.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: c.gn.danger,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(c, true),
          child: const Text('Bloquer'),
        ),
      ],
    ),
  );
  if (ok != true) return false;
  try {
    await ref.read(repositoryProvider).blockUser(u.id);
  } on ApiException catch (e) {
    if (context.mounted) showToast(context, e.displayMessage);
    return false;
  }
  // Retrait immédiat des contenus de la personne, en mémoire.
  ref.read(moderationProvider.notifier).blockUser(u.id);
  ref.read(feedProvider.notifier).removeByAuthor(u.id);
  if (context.mounted) {
    showToast(
      context,
      '${u.displayName} est bloqué·e. Ses contenus ne s’affichent plus.',
    );
  }
  return true;
}

/// Débloque (depuis « Personnes bloquées »). Retourne `true` si réussi.
Future<bool> confirmUnblock(
  BuildContext context,
  WidgetRef ref,
  ForumUser u,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text('Débloquer ${u.displayName} ?'),
      content: const Text(
        'Ses publications pourront de nouveau apparaître dans votre fil. '
        'Les abonnements retirés par le blocage ne sont pas rétablis.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(c, true),
          child: const Text('Débloquer'),
        ),
      ],
    ),
  );
  if (ok != true) return false;
  try {
    await ref.read(repositoryProvider).unblockUser(u.id);
  } on ApiException catch (e) {
    if (context.mounted) showToast(context, e.displayMessage);
    return false;
  }
  ref.read(moderationProvider.notifier).unblockUser(u.id);
  ref.invalidate(feedProvider);
  if (context.mounted) showToast(context, '${u.displayName} est débloqué·e.');
  return true;
}

Future<void> showReportSheet(BuildContext context, ReportTarget target) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => ReportSheet(target: target),
  );
}

class ReportSheet extends ConsumerStatefulWidget {
  const ReportSheet({super.key, required this.target});
  final ReportTarget target;
  @override
  ConsumerState<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<ReportSheet> {
  String? _reason;
  final _details = TextEditingController();
  bool _busy = false;
  String? _error;
  String? _reasonError;

  /// null = formulaire ; sinon confirmation (`true` si déjà signalé).
  bool? _doneAlready;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_reason == null) {
      setState(() => _reasonError = 'Choisissez un motif pour continuer.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _reasonError = null;
    });
    final repo = ref.read(repositoryProvider);
    final t = widget.target;
    try {
      final already = t.isPost
          ? await repo.reportPost(t.post!.id, _reason!, details: _details.text)
          : await repo.reportUser(t.user!.id, _reason!, details: _details.text);
      if (t.isPost) {
        // Comme le web : la publication signalée disparaît de mes listes.
        ref.read(moderationProvider.notifier).hidePost(t.post!.id);
        ref.read(feedProvider.notifier).removePost(t.post!.id);
      }
      if (mounted) setState(() => _doneAlready = already);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error =
              e.fieldError('reason') ??
              e.fieldError('details') ??
              e.displayMessage;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.target;
    final kb = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: kb),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: _doneAlready != null
              ? _confirmation(context)
              : _form(context, t),
        ),
      ),
    );
  }

  Widget _confirmation(BuildContext context) {
    final already = _doneAlready == true;
    final isPost = widget.target.isPost;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          liveRegion: true,
          header: true,
          child: Row(
            children: [
              Icon(
                already
                    ? Icons.info_outline_rounded
                    : Icons.check_circle_rounded,
                color: context.cs.primary,
                semanticLabel: '',
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  already ? 'Déjà signalé' : 'Signalement envoyé',
                  style: context.tt.titleMedium,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          already
              ? 'Vous avez déjà signalé ${isPost ? 'cette publication' : 'ce profil'}. '
                    'L’équipe de modération a déjà l’information : inutile de recommencer.'
              : 'Merci. L’équipe de modération va examiner ce signalement. '
                    '${isPost ? 'Cette publication n’apparaît plus dans votre fil. ' : ''}'
                    'Vous pouvez aussi bloquer ${widget.target.who} si vous ne voulez plus voir ses contenus.',
          style: context.tt.bodyMedium,
        ),
        const SizedBox(height: 16),
        BlockButton(label: 'Fermer', onPressed: () => Navigator.pop(context)),
      ],
    );
  }

  Widget _form(BuildContext context, ReportTarget t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text(
            t.isPost ? 'Signaler cette publication' : 'Signaler ce profil',
            style: context.tt.titleMedium,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Pourquoi signalez-vous ${t.isPost ? 'la publication' : 'le profil'} de ${t.who} ? '
          'Votre signalement est examiné par l’équipe de modération.',
          style: context.tt.bodyMedium,
        ),
        const SizedBox(height: 8),
        RadioGroup<String>(
          groupValue: _reason,
          onChanged: (v) => setState(() {
            _reason = v;
            _reasonError = null;
          }),
          child: Column(
            children: [
              for (final r in reportReasons)
                RadioListTile<String>(
                  value: r.code,
                  contentPadding: EdgeInsets.zero,
                  title: Text(r.label),
                  subtitle: Text(r.hint),
                ),
            ],
          ),
        ),
        if (_reasonError != null)
          Semantics(
            liveRegion: true,
            child: Text(
              _reasonError!,
              style: context.tt.bodyMedium?.copyWith(
                color: context.gn.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        const SizedBox(height: 8),
        TextField(
          controller: _details,
          maxLength: reportDetailsMax,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Détails facultatifs (500 caractères maximum)',
            helperText: 'N’écrivez pas d’informations personnelles inutiles.',
            alignLabelWithHint: true,
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(
              _error!,
              style: context.tt.bodyMedium?.copyWith(
                color: context.gn.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        BlockButton(
          label: 'Envoyer le signalement',
          onPressed: _send,
          loading: _busy,
        ),
        Center(
          child: TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
        ),
      ],
    );
  }
}
