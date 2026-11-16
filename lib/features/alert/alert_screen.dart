import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/models/alert.dart';
import '../../core/ui/widgets.dart';
import 'alert_controller.dart';

class AlertScreen extends ConsumerStatefulWidget {
  const AlertScreen({super.key});
  @override
  ConsumerState<AlertScreen> createState() => _AlertScreenState();
}

class _AlertScreenState extends ConsumerState<AlertScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _toEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: MediaQuery.of(context).disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final cfgAsync = ref.watch(alertConfigProvider);
    final chat = ref.watch(alertChatProvider);
    final ctl = ref.read(alertChatProvider.notifier);
    ref.listen(alertChatProvider, (prev, next) {
      _toEnd();
      if (next.composerEnabled && prev?.step != next.step) {
        _input.clear();
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _focus.requestFocus(),
        );
      }
    });

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          const RainbowRule(),
          GnHeader(
            title: 'Créer une alerte VBG',
            actions: [
              IconButton(
                tooltip: 'Mes alertes',
                icon: const Icon(Icons.inbox_rounded),
                onPressed: () => context.push('/alerts'),
              ),
            ],
          ),
          Expanded(
            child: cfgAsync.when(
              loading: () => const LoadingBox(),
              error: (e, _) => ErrorState(
                error: e,
                onRetry: () => ref.invalidate(alertConfigProvider),
              ),
              data: (cfg) {
                if (!cfg.ok || cfg.categories.isEmpty) {
                  return const EmptyState(
                    icon: Icons.pause_circle_outline_rounded,
                    title: 'Le service d’alerte est momentanément indisponible',
                    message: 'Réessayez dans quelques minutes.',
                  );
                }
                if (chat.step == AlertStep.idle) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted &&
                        ref.read(alertChatProvider).step == AlertStep.idle) {
                      ctl.start(cfg);
                    }
                  });
                }
                return _chat(context, cfg, chat, ctl);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _chat(
    BuildContext context,
    AlertConfig cfg,
    AlertChatState chat,
    AlertChatController ctl,
  ) {
    final keyboard = MediaQuery.of(context).viewInsets.bottom > 0;
    return Column(
      children: [
        Expanded(
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            decoration: BoxDecoration(
              color: context.gn.bg2,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: context.gn.border),
            ),
            child: Column(
              children: [
                _ChatHeader(),
                const Divider(),
                Expanded(
                  child: ListView(
                    controller: _scroll,
                    padding: const EdgeInsets.all(12),
                    children: [
                      Semantics(
                        liveRegion: true,
                        container: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [for (final m in chat.messages) _Bubble(m)],
                        ),
                      ),
                      _actions(context, cfg, chat, ctl),
                    ],
                  ),
                ),
                _composer(context, chat, ctl),
              ],
            ),
          ),
        ),
        if (!keyboard)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: _SosRow(
              onFire: () {
                HapticFeedback.heavyImpact();
                ctl.prepareSos(cfg);
                showToast(
                  context,
                  'Alerte préparée. Aucun service d’urgence n’a été contacté.',
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _actions(
    BuildContext context,
    AlertConfig cfg,
    AlertChatState chat,
    AlertChatController ctl,
  ) {
    switch (chat.step) {
      case AlertStep.category:
        return _Replies(
          items: [
            for (final c in cfg.categories) (c.name, () => ctl.pickCategory(c)),
          ],
        );
      case AlertStep.contact:
        return _Replies(
          items: [
            ('Mon e-mail', () => ctl.chooseContact('email')),
            ('Mon téléphone', () => ctl.chooseContact('phone')),
            ('Rester anonyme', () => ctl.chooseContact('none')),
          ],
        );
      case AlertStep.confirm:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Summary(chat),
            _Replies(
              items: [
                ('J’accepte et j’envoie l’alerte', ctl.send),
                ('Recommencer', () => ctl.start(cfg)),
              ],
            ),
          ],
        );
      case AlertStep.sending:
        return const Padding(
          padding: EdgeInsets.all(12),
          child: Center(child: LoadingBox(label: 'Envoi en cours…')),
        );
      case AlertStep.queued:
        return _Replies(items: [('Réessayer l’envoi', ctl.send)]);
      case AlertStep.done:
        return _Replies(
          items: [
            if (chat.ticket != null && chat.ticket!.isNotEmpty)
              (
                'Suivre mon alerte',
                () => context.push(
                  '/alerts/${Uri.encodeComponent(chat.ticket!)}',
                ),
              ),
            ('Créer une autre alerte', () => ctl.start(cfg)),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _composer(
    BuildContext context,
    AlertChatState chat,
    AlertChatController ctl,
  ) {
    final enabled = chat.composerEnabled;
    void submit() {
      final t = _input.text;
      if (t.trim().isEmpty) return;
      _input.clear();
      ctl.submitText(t);
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.gn.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: _input,
              focusNode: _focus,
              enabled: enabled,
              minLines: 1,
              maxLines: 5,
              maxLength: 4000,
              buildCounter: (
                _, {
                required currentLength,
                required isFocused,
                maxLength,
              }) => null,
              keyboardType: chat.step == AlertStep.email
                  ? TextInputType.emailAddress
                  : (chat.step == AlertStep.phone
                        ? TextInputType.phone
                        : TextInputType.multiline),
              textInputAction: chat.step == AlertStep.description
                  ? TextInputAction.newline
                  : TextInputAction.send,
              autofillHints: const [],
              enableSuggestions: false,
              autocorrect: false,
              decoration: InputDecoration(hintText: chat.composerHint),
              onSubmitted: chat.step == AlertStep.description
                  ? null
                  : (_) => submit(),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: enabled ? submit : null,
              child: const Text('Envoyer'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: const BoxDecoration(
        color: GnPalette.ink2,
        borderRadius: BorderRadius.vertical(top: Radius.circular(19)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: GnPalette.spectrum),
              shape: BoxShape.circle,
            ),
            child: const ExcludeSemantics(
              child: Text(
                'G',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Assistant GANXÔ',
                  style: context.tt.titleSmall?.copyWith(color: Colors.white),
                ),
                Text(
                  'Alerte VBG · transmise à l’équipe',
                  style: context.tt.bodySmall?.copyWith(
                    color: const Color(0xFFD5D0EA),
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.lock_rounded,
                      size: 14,
                      color: const Color(0xFF7FE0A5),
                      semanticLabel: '',
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Échange sécurisé',
                      style: context.tt.labelSmall?.copyWith(
                        color: const Color(0xFF7FE0A5),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.m);
  final ChatMsg m;

  @override
  Widget build(BuildContext context) {
    final me = m.role == ChatRole.me;
    final ok = m.role == ChatRole.success;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bg = me
        ? context.cs.primary
        : ok
        ? (dark ? const Color(0xFF12302A) : const Color(0xFFE4F6EE))
        : context.cs.surface;
    final fg = me ? context.cs.onPrimary : context.cs.onSurface;
    return Align(
      alignment: me ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.82,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18).copyWith(
            bottomRight: me ? const Radius.circular(4) : null,
            bottomLeft: me ? null : const Radius.circular(4),
          ),
          border: me
              ? null
              : Border.all(color: ok ? context.gn.ok : context.gn.border),
        ),
        child: Semantics(
          label: me ? 'Vous : ${m.text}' : 'Assistant : ${m.text}',
          excludeSemantics: true,
          child: Text(
            m.text,
            style: context.tt.bodyMedium?.copyWith(color: fg),
          ),
        ),
      ),
    );
  }
}

class _Replies extends StatelessWidget {
  const _Replies({required this.items});
  final List<(String, VoidCallback)> items;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 4),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: 'Réponses proposées',
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (label, fn) in items)
              ActionChip(
                label: Text(label),
                onPressed: fn,
                backgroundColor: context.cs.surface,
                side: BorderSide(color: context.cs.primary, width: 1.5),
                labelStyle: context.tt.labelLarge?.copyWith(
                  color: context.cs.primary,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 12,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.chat);
  final AlertChatState chat;
  @override
  Widget build(BuildContext context) {
    final contact = chat.email.isNotEmpty
        ? chat.email
        : (chat.phone.isNotEmpty ? chat.phone : 'Anonyme');
    final msg = chat.message.length > 160
        ? '${chat.message.substring(0, 160)}…'
        : chat.message;
    Widget row(String k, String v) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(k.toUpperCase(), style: context.tt.labelSmall),
          Text(v, style: context.tt.bodyMedium),
        ],
      ),
    );
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.gn.border2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          row('Type', chat.category?.name ?? ''),
          row('Message', msg),
          row('Contact', contact),
          if (chat.error != null)
            Semantics(
              liveRegion: true,
              child: Text(
                chat.error!,
                style: context.tt.bodyMedium?.copyWith(
                  color: context.gn.danger,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Bouton SOS : maintenir 2 s. Prépare l'alerte, ne contacte aucun service d'urgence.
class _SosRow extends StatefulWidget {
  const _SosRow({required this.onFire});
  final VoidCallback onFire;
  @override
  State<_SosRow> createState() => _SosRowState();
}

class _SosRowState extends State<_SosRow> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 2))
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) {
            _c.value = 0;
            widget.onFire();
          }
        });

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _start() => _c.forward(from: 0);
  void _stop() {
    if (_c.status != AnimationStatus.completed) _c.reverse(from: _c.value);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Semantics(
          button: true,
          label: 'SOS : maintenir 2 secondes',
          hint: 'Prépare votre alerte. Ne contacte aucun service d’urgence.',
          onLongPress: widget.onFire,
          excludeSemantics: true,
          child: Listener(
            onPointerDown: (_) => _start(),
            onPointerUp: (_) => _stop(),
            onPointerCancel: (_) => _stop(),
            child: SizedBox(
              width: 64,
              height: 64,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: GnPalette.sos,
                      shape: BoxShape.circle,
                    ),
                    child: const Text(
                      'SOS',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'Montserrat',
                        fontSize: 15,
                      ),
                    ),
                  ),
                  AnimatedBuilder(
                    animation: _c,
                    builder: (_, _) => SizedBox(
                      width: 64,
                      height: 64,
                      child: CircularProgressIndicator(
                        value: _c.value,
                        strokeWidth: 4,
                        color: GnPalette.yellow,
                        backgroundColor: Colors.transparent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: 'Maintenez 2 s', style: context.tt.labelLarge),
                TextSpan(
                  text: ' pour préparer votre alerte. Ce bouton ne contacte aucun service d’urgence.',
                  style: context.tt.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
