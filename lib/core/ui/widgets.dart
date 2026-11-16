import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme.dart';
import '../network/api_exception.dart';

/// Filet arc-en-ciel (spectre du logo), purement décoratif.
class RainbowRule extends StatelessWidget {
  const RainbowRule({super.key, this.height = 4});
  final double height;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        height: height,
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: GnPalette.spectrum),
        ),
      ),
    );
  }
}

/// En-tête de page : titre (h1) + logo.
class GnHeader extends StatelessWidget {
  const GnHeader({super.key, required this.title, this.leading, this.actions});
  final String title;
  final Widget? leading;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 6),
      child: Row(
        children: [
          ?leading,
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: context.tt.titleLarge,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          ...?actions,
          Padding(
            padding: const EdgeInsets.only(left: 6, right: 8),
            child: Image.asset(
              dark
                  ? 'assets/images/logo-blanc.png'
                  : 'assets/images/logo-couleur.png',
              height: 24,
              semanticLabel: 'GANXÔ',
            ),
          ),
        ],
      ),
    );
  }
}

/// Zone d'état : erreur avec bouton « Réessayer ».
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.error, this.onRetry});
  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final msg = error is ApiException
        ? (error as ApiException).displayMessage
        : 'Une erreur est survenue. Réessayez dans un instant.';
    final maintenance =
        error is ApiException && (error as ApiException).isMaintenance;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              maintenance
                  ? Icons.construction_rounded
                  : Icons.cloud_off_rounded,
              size: 44,
              color: context.gn.muted,
              semanticLabel: '',
            ),
            const SizedBox(height: 14),
            Semantics(
              liveRegion: true,
              child: Text(
                msg,
                textAlign: TextAlign.center,
                style: context.tt.bodyLarge,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 18),
              FilledButton(onPressed: onRetry, child: const Text('Réessayer')),
            ],
          ],
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: context.gn.chip,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 30,
                color: context.cs.primary,
                semanticLabel: '',
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: context.tt.titleMedium,
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(
                message!,
                style: context.tt.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[const SizedBox(height: 18), action!],
          ],
        ),
      ),
    );
  }
}

class LoadingBox extends StatelessWidget {
  const LoadingBox({super.key, this.label = 'Chargement…'});
  final String label;
  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      label: label,
      liveRegion: true,
      child: const CircularProgressIndicator(),
    ),
  );
}

/// Avatar réseau avec repli sur l'initiale (couleur stable selon l'identifiant).
class GnAvatar extends StatelessWidget {
  const GnAvatar({
    super.key,
    required this.name,
    this.url = '',
    this.id = 0,
    this.size = 40,
  });
  final String name;
  final String url;
  final int id;
  final double size;

  static const _cols = [
    Color(0xFF5B2BB8),
    Color(0xFF0B6B54),
    Color(0xFFB33A00),
    Color(0xFF2B33C9),
    Color(0xFF17703A),
    Color(0xFF8A1F5B),
  ];

  @override
  Widget build(BuildContext context) {
    final initial = name.isEmpty
        ? '?'
        : String.fromCharCode(name.runes.first).toUpperCase();
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      color: _cols[id.abs() % _cols.length],
      child: Text(
        initial,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.42,
        ),
      ),
    );
    return ExcludeSemantics(
      child: ClipOval(
        child: url.isEmpty
            ? fallback
            : Image.network(
                url,
                width: size,
                height: size,
                fit: BoxFit.cover,
                cacheWidth: (size * 3).round(),
                errorBuilder: (_, _, _) => fallback,
                loadingBuilder: (c, child, p) => p == null ? child : fallback,
              ),
      ),
    );
  }
}

/// Affiche un message court (SnackBar) et l'annonce aux lecteurs d'écran.
void showToast(BuildContext context, String message) {
  final m = ScaffoldMessenger.maybeOf(context);
  m?.hideCurrentSnackBar();
  m?.showSnackBar(
    SnackBar(content: Text(message), duration: const Duration(seconds: 4)),
  );
  SemanticsService.sendAnnouncement(
    View.of(context),
    message,
    Directionality.of(context),
  );
}

/// Ouvre une adresse dans le navigateur (jamais dans l'application).
Future<void> openExternal(BuildContext context, String url) async {
  final ok = await launchUrl(
    Uri.parse(url),
    mode: LaunchMode.externalApplication,
  ).catchError((_) => false);
  if (!ok && context.mounted) {
    showToast(context, 'Impossible d’ouvrir le navigateur. Adresse : $url');
  }
}

/// Bouton plein large (SOS, validations...).
class BlockButton extends StatelessWidget {
  const BlockButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      onPressed: loading ? null : onPressed,
      child: loading
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : Text(label),
    ),
  );
}

/// Étiquette non interactive (catégorie, durée de lecture...). Contrairement à
/// un `Chip`, elle n'est pas annoncée comme une case à cocher par TalkBack.
class GnTag extends StatelessWidget {
  const GnTag(this.label, {super.key, this.upper = false, this.color, this.bg});
  final String label;
  final bool upper;
  final Color? color;
  final Color? bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg ?? context.gn.chip,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        upper ? label.toUpperCase() : label,
        style: context.tt.labelMedium?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
          letterSpacing: upper ? 0.5 : null,
        ),
      ),
    );
  }
}
