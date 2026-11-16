import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/ui/widgets.dart';
import '../../core/util/format.dart';
import 'alert_controller.dart';

class MyAlertsScreen extends ConsumerWidget {
  const MyAlertsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(myAlertsProvider);
    final pending = ref.watch(pendingAlertsProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(title: const Text('Mes alertes')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await ref.read(alertQueueRunnerProvider).flush();
            ref.invalidate(myAlertsProvider);
            await ref
                .read(myAlertsProvider.future)
                .then((_) {}, onError: (_) {});
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Les alertes envoyées depuis cet appareil ou depuis votre compte. '
                'Seules vous les voyez.',
                style: context.tt.bodyMedium,
              ),
              const SizedBox(height: 14),
              if (pending.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: context.gn.bg2,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: context.gn.border2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plural(pending.length, 'alerte') +
                            (pending.length > 1
                                ? ' en attente d’envoi'
                                : ' en attente d’envoi'),
                        style: context.tt.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Conservée sur le téléphone (chiffrée) tant que le réseau manque.',
                        style: context.tt.bodySmall,
                      ),
                      const SizedBox(height: 10),
                      FilledButton(
                        onPressed: () async {
                          final r = await ref
                              .read(alertQueueRunnerProvider)
                              .flush();
                          if (context.mounted) {
                            showToast(
                              context,
                              r.remaining == 0 ? 'Alerte envoyée.' : 'Toujours impossible d’envoyer. Réessayez plus tard.',
                            );
                          }
                        },
                        child: const Text('Renvoyer maintenant'),
                      ),
                    ],
                  ),
                ),
              alerts.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(40),
                  child: LoadingBox(),
                ),
                error: (e, _) => SizedBox(
                  height: 300,
                  child: ErrorState(
                    error: e,
                    onRetry: () => ref.invalidate(myAlertsProvider),
                  ),
                ),
                data: (list) {
                  if (list.isEmpty) {
                    return const SizedBox(
                      height: 320,
                      child: EmptyState(
                        icon: Icons.inbox_outlined,
                        title: 'Aucune alerte pour le moment',
                        message: 'Quand vous créez une alerte, elle apparaît ici avec les réponses de l’équipe.',
                      ),
                    );
                  }
                  return Column(
                    children: [
                      for (final a in list)
                        Card(
                          elevation: 0,
                          margin: const EdgeInsets.only(bottom: 10),
                          color: context.cs.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: context.gn.border),
                          ),
                          child: ListTile(
                            minTileHeight: 64,
                            title: Text(
                              'Alerte ${a.ticket}',
                              style: context.tt.titleSmall,
                            ),
                            subtitle: Text('Envoyée le ${dateFr(a.createdAt)}'),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => context.push(
                              '/alerts/${Uri.encodeComponent(a.ticket)}',
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
