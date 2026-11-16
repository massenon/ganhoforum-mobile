import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/models/alert.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/ui/widgets.dart';
import '../../core/util/format.dart';
import 'alert_controller.dart';

/// Conversation d'une alerte : messages de la personne et de l'équipe + réponse.
class AlertThreadScreen extends ConsumerStatefulWidget {
  const AlertThreadScreen({super.key, required this.ticket});
  final String ticket;
  @override
  ConsumerState<AlertThreadScreen> createState() => _AlertThreadScreenState();
}

class _AlertThreadScreenState extends ConsumerState<AlertThreadScreen> {
  final _c = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _c.text.trim();
    if (text.isEmpty || _sending) return;
    final keys = ref.read(idempotencyKeysProvider);
    final scope = 'alert-reply:${widget.ticket}';
    final key = keys.keyFor(scope, text);
    setState(() => _sending = true);
    try {
      await ref
          .read(repositoryProvider)
          .replyAlert(widget.ticket, text, idempotencyKey: key);
      keys.release(scope, text);
      _c.clear();
      ref.invalidate(alertThreadProvider(widget.ticket));
      if (mounted) showToast(context, 'Message envoyé.');
    } on ApiException catch (e) {
      if (mounted) {
        // La même clé sera réutilisée si la personne renvoie le même texte.
        showToast(context, e.fieldError('comment') ?? e.displayMessage);
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final thread = ref.watch(alertThreadProvider(widget.ticket));
    return Scaffold(
      appBar: AppBar(
        title: Text('Alerte ${widget.ticket}'),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(alertThreadProvider(widget.ticket)),
          ),
        ],
      ),
      body: SafeArea(
        child: thread.when(
          loading: () => const LoadingBox(),
          error: (e, _) => ErrorState(
            error: e,
            onRetry: () => ref.invalidate(alertThreadProvider(widget.ticket)),
          ),
          data: (t) => Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(alertThreadProvider(widget.ticket));
                    await ref.read(alertThreadProvider(widget.ticket).future);
                  },
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _StatusBanner(t),
                      const SizedBox(height: 10),
                      for (final m in t.messages) _Msg(m),
                    ],
                  ),
                ),
              ),
              if (t.closed)
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    'Cette alerte est clôturée. Vous pouvez en créer une nouvelle à tout moment.',
                    style: context.tt.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: context.gn.border)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Semantics(
                          label: 'Message à l’équipe',
                          textField: true,
                          child: TextField(
                            controller: _c,
                            minLines: 1,
                            maxLines: 5,
                            maxLength: 4000,
                            buildCounter: (
                              _, {
                              required currentLength,
                              required isFocused,
                              maxLength,
                            }) => null,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              hintText: 'Écrire un message à l’équipe…',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 48,
                        child: FilledButton(
                          onPressed: _sending ? null : _send,
                          child: _sending
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : const Text('Envoyer'),
                        ),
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

class _StatusBanner extends StatelessWidget {
  const _StatusBanner(this.t);
  final AlertThread t;
  @override
  Widget build(BuildContext context) {
    final label = t.closed ? 'Clôturée' : 'En cours de traitement';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.gn.bg2,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.gn.border),
      ),
      child: Row(
        children: [
          Icon(
            t.closed ? Icons.check_circle_rounded : Icons.hourglass_top_rounded,
            color: t.closed ? context.gn.ok : context.cs.primary,
            semanticLabel: '',
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text('Statut : $label', style: context.tt.labelLarge),
          ),
        ],
      ),
    );
  }
}

class _Msg extends StatelessWidget {
  const _Msg(this.m);
  final AlertMessage m;
  @override
  Widget build(BuildContext context) {
    final team = m.fromTeam;
    final who = team ? 'Équipe GANXÔ' : 'Vous';
    return Align(
      alignment: team ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.85,
        ),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: team ? context.gn.bg2 : context.cs.primary,
          borderRadius: BorderRadius.circular(16),
          border: team ? Border.all(color: context.gn.border) : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              m.at == null ? who : '$who · ${relativeTime(m.at)}',
              style: context.tt.labelSmall?.copyWith(
                color: team ? context.gn.muted : context.cs.onPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              m.text,
              style: context.tt.bodyMedium?.copyWith(
                color: team ? context.cs.onSurface : context.cs.onPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
