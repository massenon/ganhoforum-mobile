import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'models/forum.dart';
import 'ui/widgets.dart';

/// Partage l'adresse publique d'une publication (jamais son texte).
/// Sans `url` (publication non publique) : rien n'est proposé ni partagé.
/// Si la feuille de partage du système est indisponible : copie du lien.
Future<void> sharePost(BuildContext context, Post p) async {
  final url = p.url;
  if (url == null || url.isEmpty) return;
  try {
    final r = await SharePlus.instance.share(ShareParams(uri: Uri.parse(url)));
    if (r.status != ShareResultStatus.unavailable) return;
  } catch (_) {
    // repli ci-dessous
  }
  if (context.mounted) await copyLink(context, url);
}

Future<void> copyLink(BuildContext context, String url) async {
  await Clipboard.setData(ClipboardData(text: url));
  if (context.mounted) showToast(context, 'Lien copié dans le presse-papiers.');
}
