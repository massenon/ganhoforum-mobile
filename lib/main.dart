import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/providers.dart';
import 'core/storage/app_prefs.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  // Cache d'images en mémoire plus large (couvertures de BD, planches) : moins de re-téléchargements.
  PaintingBinding.instance.imageCache
    ..maximumSize = 300
    ..maximumSizeBytes = 150 << 20;
  final prefs = await AppPrefs.open();
  runApp(
    ProviderScope(
      // Pas de nouvelle tentative automatique : les écrans proposent « Réessayer ».
      retry: (count, error) => null,
      overrides: [prefsProvider.overrideWithValue(prefs)],
      child: const GanhoApp(),
    ),
  );
}
