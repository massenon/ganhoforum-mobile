import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/models/forum.dart';
import '../../core/ui/widgets.dart';

/// Durée d'affichage d'un élément de story.
const storyDuration = Duration(seconds: 6);

Future<void> openStoryViewer(
  BuildContext context,
  List<StoryGroup> groups,
  int index,
) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => StoryViewer(groups: groups, initialGroup: index),
    ),
  );
}

/// Visionneuse plein écran (lecture seule) : barre de progression, toucher à
/// droite = suivant, à gauche = précédent, maintien = pause, croix = fermer.
/// Sans animations (réglage système) ou avec un lecteur d'écran : pas
/// d'avance automatique, la navigation reste manuelle (WCAG 2.2.1).
class StoryViewer extends StatefulWidget {
  const StoryViewer({
    super.key,
    required this.groups,
    this.initialGroup = 0,
    this.duration = storyDuration,
  });
  final List<StoryGroup> groups;
  final int initialGroup;
  final Duration duration;

  @override
  State<StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<StoryViewer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late int _g;
  int _i = 0;
  bool _manual = false;

  StoryGroup get _group => widget.groups[_g];
  StoryItem get _item => _group.items[_i];

  @override
  void initState() {
    super.initState();
    _g = widget.initialGroup.clamp(0, widget.groups.length - 1);
    _c = AnimationController(vsync: this, duration: widget.duration)
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _next();
      });
  }

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final mq = MediaQuery.of(context);
    final manual = mq.disableAnimations || mq.accessibleNavigation;
    if (!_started || manual != _manual) {
      _started = true;
      _manual = manual;
      _restart();
    }
  }

  void _restart() {
    _c.stop();
    _c.value = 0;
    if (!_manual) _c.forward();
    _announce();
  }

  void _announce() {
    if (!mounted) return;
    final it = _item;
    SemanticsService.sendAnnouncement(
      View.of(context),
      'Story de ${_group.isMe ? 'vous' : _group.user.displayName}'
      '${it.text.isNotEmpty ? ' : ${it.text}' : ''}. '
      '${_i + 1} sur ${_group.items.length}.',
      Directionality.of(context),
    );
  }

  void _next() {
    if (_i < _group.items.length - 1) {
      setState(() => _i++);
    } else if (_g < widget.groups.length - 1) {
      setState(() {
        _g++;
        _i = 0;
      });
    } else {
      Navigator.of(context).maybePop();
      return;
    }
    _restart();
  }

  void _prev() {
    if (_i > 0) {
      setState(() => _i--);
    } else if (_g > 0) {
      setState(() {
        _g--;
        _i = widget.groups[_g].items.length - 1;
      });
    }
    _restart();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final it = _item;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Média
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.only(top: 56, bottom: 8),
                child: it.isVideo ? _videoPlaceholder(context, it) : _image(it),
              ),
            ),
            // Zones tactiles : gauche = précédent, droite = suivant, maintien = pause
            Positioned.fill(
              top: 56,
              child: Row(
                children: [
                  Expanded(
                    flex: 1,
                    child: Semantics(
                      button: true,
                      label: 'Élément précédent',
                      onTap: _prev,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _prev,
                        onLongPressStart: (_) => _c.stop(),
                        onLongPressEnd: (_) {
                          if (!_manual) _c.forward();
                        },
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Semantics(
                      button: true,
                      label: 'Élément suivant',
                      onTap: _next,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _next,
                        onLongPressStart: (_) => _c.stop(),
                        onLongPressEnd: (_) {
                          if (!_manual) _c.forward();
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // En-tête : progression, auteur, fermer
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 4, 6),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black87, Colors.transparent],
                  ),
                ),
                child: Column(
                  children: [
                    Semantics(
                      label:
                          'Élément ${_i + 1} sur ${_group.items.length}',
                      excludeSemantics: true,
                      child: Row(
                        children: [
                          for (var k = 0; k < _group.items.length; k++)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                child: _Segment(
                                  controller: _c,
                                  state: k < _i
                                      ? 1
                                      : (k == _i ? 0 : -1),
                                  manual: _manual,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        GnAvatar(
                          name: _group.user.displayName,
                          url: _group.user.avatar,
                          id: _group.user.id,
                          size: 34,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _group.isMe ? 'Votre story' : _group.user.displayName,
                            style: context.tt.titleSmall?.copyWith(
                              color: Colors.white,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Fermer la story',
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          icon: const Icon(Icons.close_rounded),
                          color: Colors.white,
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            // Légende
            if (it.text.isNotEmpty)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black87],
                      ),
                    ),
                    child: Text(
                      it.text,
                      style: context.tt.bodyLarge?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            if (_manual)
              Positioned(
                left: 0,
                right: 0,
                bottom: it.text.isNotEmpty ? 90 : 12,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Touchez à droite pour continuer',
                      style: context.tt.labelMedium?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _image(StoryItem it) => Image.network(
    it.mediaUrl,
    fit: BoxFit.contain,
    semanticLabel: it.text.isNotEmpty ? it.text : 'Image de la story',
    errorBuilder: (_, _, _) => const Center(
      child: Text(
        'Image indisponible',
        style: TextStyle(color: Colors.white),
      ),
    ),
    loadingBuilder: (c, child, p) => p == null
        ? child
        : const Center(child: CircularProgressIndicator()),
  );

  Widget _videoPlaceholder(BuildContext context, StoryItem it) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.play_circle_outline_rounded, color: Colors.white, size: 72),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => openExternal(context, it.mediaUrl),
          icon: const Icon(Icons.open_in_new_rounded),
          label: const Text('Ouvrir la vidéo'),
        ),
      ],
    ),
  );
}

/// Segment de progression : état -1 = à venir, 0 = en cours, 1 = terminé.
class _Segment extends StatelessWidget {
  const _Segment({
    required this.controller,
    required this.state,
    required this.manual,
  });
  final AnimationController controller;
  final int state;
  final bool manual;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: SizedBox(
        height: 4,
        child: state == 0 && !manual
            ? AnimatedBuilder(
                animation: controller,
                builder: (_, _) => LinearProgressIndicator(
                  value: controller.value,
                  minHeight: 4,
                  backgroundColor: Colors.white30,
                  valueColor: const AlwaysStoppedAnimation(Colors.white),
                ),
              )
            : LinearProgressIndicator(
                value: state == 1 || (state == 0 && manual) ? 1 : 0,
                minHeight: 4,
                backgroundColor: Colors.white30,
                valueColor: const AlwaysStoppedAnimation(Colors.white),
              ),
      ),
    );
  }
}
