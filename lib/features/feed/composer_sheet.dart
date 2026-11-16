import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/models/forum.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';

/// Feuille de publication (texte brut). Retourne la publication créée.
Future<Post?> showComposer(
  BuildContext context, {
  int? threadId,
  String title = 'Nouvelle publication',
  String hint = 'Exprimez-vous ?',
  String action = 'Publier',
}) {
  return showModalBottomSheet<Post>(
    useRootNavigator: true,
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) =>
        _Composer(threadId: threadId, title: title, hint: hint, action: action),
  );
}

class _Composer extends ConsumerStatefulWidget {
  const _Composer({
    this.threadId,
    required this.title,
    required this.hint,
    required this.action,
  });
  final int? threadId;
  final String title;
  final String hint;
  final String action;
  @override
  ConsumerState<_Composer> createState() => _ComposerState();
}

class _ComposerState extends ConsumerState<_Composer> {
  final _c = TextEditingController();
  bool _busy = false;
  String? _error;
  static const _max = 1000;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _c.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Écrivez quelque chose avant de publier.');
      return;
    }
    final keys = ref.read(idempotencyKeysProvider);
    final scope = 'post:${widget.threadId ?? 0}';
    final key = keys.keyFor(
      scope,
      text,
    ); // même clé si on renvoie le même texte
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final p = await ref
          .read(repositoryProvider)
          .publish(text, threadId: widget.threadId, idempotencyKey: key);
      keys.release(scope, text);
      if (mounted) Navigator.of(context).pop(p);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.fieldError('text') ?? e.displayMessage;
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(widget.title, style: context.tt.titleMedium),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _c,
            autofocus: true,
            minLines: 4,
            maxLines: 8,
            maxLength: _max,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: widget.hint,
              errorText: _error,
              helperText:
                  'Texte brut. Ne partagez pas d’informations personnelles.',
              helperMaxLines: 2,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.public_rounded,
                size: 20,
                color: context.gn.muted,
                semanticLabel: '',
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Visible par tout le monde',
                  style: context.tt.bodySmall,
                ),
              ),
              FilledButton(
                onPressed: _busy ? null : _send,
                child: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : Text(widget.action),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
