import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/alert.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/idempotency.dart';
import '../../core/providers.dart';
import '../../core/util/format.dart';

final alertConfigProvider = FutureProvider<AlertConfig>((ref) {
  return ref.watch(repositoryProvider).alertConfig();
});

/// Mes alertes (celles de ce compte ET de cet appareil).
final myAlertsProvider = FutureProvider.autoDispose<List<AlertSummary>>((ref) {
  return ref.watch(repositoryProvider).alerts();
});

final alertThreadProvider = FutureProvider.autoDispose
    .family<AlertThread, String>((ref, ticket) {
      return ref.watch(repositoryProvider).alertThread(ticket);
    });

/// Alertes enregistrées sur l'appareil mais pas encore acceptées par le serveur.
final pendingAlertsProvider = FutureProvider.autoDispose<List<PendingAction>>((
  ref,
) {
  return ref.watch(pendingQueueProvider).all();
});

/// Renvoie les alertes en file d'attente (reprise de l'application, bouton).
class AlertQueueRunner {
  AlertQueueRunner(this.ref);
  final Ref ref;

  Future<FlushReport> flush() async {
    final repo = ref.read(repositoryProvider);
    final report = await ref.read(pendingQueueProvider).flush((a) async {
      if (a.kind == 'alert') {
        return repo.createAlert(a.body, idempotencyKey: a.idempotencyKey);
      }
      return null;
    });
    ref.invalidate(pendingAlertsProvider);
    if (report.sent.isNotEmpty) ref.invalidate(myAlertsProvider);
    return report;
  }
}

final alertQueueRunnerProvider = Provider<AlertQueueRunner>(
  (ref) => AlertQueueRunner(ref),
);

enum ChatRole { bot, me, success, team }

class ChatMsg {
  const ChatMsg(this.role, this.text);
  final ChatRole role;
  final String text;
}

enum AlertStep {
  idle,
  category,
  description,
  contact,
  email,
  phone,
  confirm,
  sending,
  queued,
  done,
}

class AlertChatState {
  const AlertChatState({
    this.step = AlertStep.idle,
    this.messages = const [],
    this.category,
    this.message = '',
    this.email = '',
    this.phone = '',
    this.ticket,
    this.sos = false,
    this.error,
    this.pending,
  });

  final AlertStep step;
  final List<ChatMsg> messages;
  final AlertCategory? category;
  final String message;
  final String email;
  final String phone;
  final String? ticket;
  final bool sos;

  /// Erreur du dernier envoi (affichée sous le résumé).
  final String? error;

  /// Action conservée sur l'appareil quand le réseau a manqué.
  final PendingAction? pending;

  bool get composerEnabled =>
      step == AlertStep.description ||
      step == AlertStep.email ||
      step == AlertStep.phone;

  String get composerHint {
    switch (step) {
      case AlertStep.description:
        return 'Décrivez la situation…';
      case AlertStep.email:
        return 'vous@exemple.org';
      case AlertStep.phone:
        return '+229 …';
      default:
        return 'Choisissez une réponse ci-dessus…';
    }
  }

  AlertChatState copy({
    AlertStep? step,
    List<ChatMsg>? messages,
    AlertCategory? category,
    String? message,
    String? email,
    String? phone,
    String? ticket,
    bool? sos,
    String? error,
    bool clearError = false,
    PendingAction? pending,
    bool clearPending = false,
  }) => AlertChatState(
    step: step ?? this.step,
    messages: messages ?? this.messages,
    category: category ?? this.category,
    message: message ?? this.message,
    email: email ?? this.email,
    phone: phone ?? this.phone,
    ticket: ticket ?? this.ticket,
    sos: sos ?? this.sos,
    error: clearError ? null : (error ?? this.error),
    pending: clearPending ? null : (pending ?? this.pending),
  );
}

const sosMessage =
    'J’ai besoin d’aide. Je ne suis pas en sécurité en ce moment.';

/// Conversation guidée de création d'alerte (même parcours que le simulateur).
class AlertChatController extends Notifier<AlertChatState> {
  @override
  AlertChatState build() => const AlertChatState();

  AlertConfig? _cfg;

  void _say(ChatRole r, String t) {
    state = state.copy(messages: [...state.messages, ChatMsg(r, t)]);
  }

  /// Démarre (ou redémarre) la conversation.
  void start(AlertConfig cfg) {
    _cfg = cfg;
    state = const AlertChatState(step: AlertStep.category);
    _say(
      ChatRole.bot,
      'Bonjour, je suis là pour vous aider à envoyer une alerte à l’équipe GANXÔ. '
      'Vous pouvez vous arrêter à tout moment. Que s’est-il passé ?',
    );
  }

  void pickCategory(AlertCategory c) {
    if (state.step != AlertStep.category) return;
    _say(ChatRole.me, c.name);
    state = state.copy(category: c, step: AlertStep.description);
    _say(
      ChatRole.bot,
      'Merci de me l’avoir dit. Racontez-moi ce qui s’est passé, avec vos mots : '
      'où, quand, qui est concerné·e. (${_cfg?.descMin ?? 10} caractères minimum)',
    );
  }

  /// Texte saisi dans le champ, selon l'étape.
  void submitText(String raw) {
    final v = raw.trim();
    if (v.isEmpty) return;
    switch (state.step) {
      case AlertStep.description:
        final min = _cfg?.descMin ?? 10;
        if (v.length < min) {
          _say(
            ChatRole.bot,
            'Pouvez-vous écrire quelques mots de plus ? ($min caractères minimum)',
          );
          return;
        }
        final max = _cfg?.descMax ?? 4000;
        final msg = v.length > max ? v.substring(0, max) : v;
        _say(ChatRole.me, v);
        state = state.copy(message: msg);
        _askContact();
      case AlertStep.email:
        if (!looksLikeEmail(v)) {
          _say(
            ChatRole.bot,
            'Cette adresse ne semble pas valide. Pouvez-vous la vérifier ?',
          );
          return;
        }
        _say(ChatRole.me, v);
        state = state.copy(email: v);
        _confirm();
      case AlertStep.phone:
        _say(ChatRole.me, v);
        state = state.copy(phone: v);
        _confirm();
      default:
        return;
    }
  }

  void _askContact() {
    state = state.copy(step: AlertStep.contact);
    _say(
      ChatRole.bot,
      'Souhaitez-vous laisser un moyen de vous répondre ? C’est facultatif : '
      'vous pourrez aussi suivre la réponse dans l’application.',
    );
  }

  void chooseContact(String kind) {
    if (state.step != AlertStep.contact) return;
    switch (kind) {
      case 'email':
        _say(ChatRole.me, 'Mon e-mail');
        state = state.copy(step: AlertStep.email);
        _say(ChatRole.bot, 'Quelle est votre adresse e-mail ?');
      case 'phone':
        _say(ChatRole.me, 'Mon téléphone');
        state = state.copy(step: AlertStep.phone);
        _say(ChatRole.bot, 'Quel est votre numéro de téléphone ?');
      default:
        _say(ChatRole.me, 'Rester anonyme');
        _confirm();
    }
  }

  void _confirm() {
    state = state.copy(step: AlertStep.confirm, clearError: true);
    _say(
      ChatRole.bot,
      'Voici le résumé de votre alerte. En l’envoyant, vous acceptez qu’elle soit '
      'transmise, de façon confidentielle, à l’équipe d’écoute.',
    );
  }

  /// SOS (maintien 2 s) : prépare l'alerte sans contacter aucun service d'urgence.
  void prepareSos(AlertConfig cfg) {
    _cfg = cfg;
    final cat = cfg.categories.firstWhere(
      (c) => c.name.toLowerCase().startsWith('autre'),
      orElse: () => cfg.categories.isNotEmpty
          ? cfg.categories.last
          : const AlertCategory(0, 'Autre situation'),
    );
    state = AlertChatState(
      step: AlertStep.confirm,
      category: cat,
      message: sosMessage,
      sos: true,
    );
    _say(ChatRole.me, 'SOS');
    _say(
      ChatRole.bot,
      'Votre alerte est préparée avec le bouton SOS. Aucun service d’urgence n’a été '
      'contacté. Vérifiez le message, puis envoyez.',
    );
  }

  /// Corps envoyé à l'API.
  Map<String, dynamic> buildBody() => {
    'category': state.category?.id ?? 0,
    'message': state.message,
    if (state.email.isNotEmpty) 'email': state.email,
    if (state.phone.isNotEmpty) 'phone': state.phone,
  };

  /// Envoi : l'action est d'abord enregistrée (chiffrée) avec sa clé
  /// d'idempotence, puis envoyée ; en cas de coupure elle reste en file.
  Future<void> send() async {
    if (state.step != AlertStep.confirm && state.step != AlertStep.queued) {
      return;
    }
    final queue = ref.read(pendingQueueProvider);
    final repo = ref.read(repositoryProvider);
    var pending = state.pending;
    pending ??= await queue.enqueue(
      kind: 'alert',
      path: 'alerts',
      body: buildBody(),
    );
    if (state.step == AlertStep.confirm) {
      _say(ChatRole.me, 'J’accepte et j’envoie l’alerte');
    }
    state = state.copy(
      step: AlertStep.sending,
      pending: pending,
      clearError: true,
    );
    try {
      final ticket = await repo.createAlert(
        pending.body,
        idempotencyKey: pending.idempotencyKey,
      );
      await queue.remove(pending.id);
      ref.invalidate(pendingAlertsProvider);
      ref.invalidate(myAlertsProvider);
      state = state.copy(
        step: AlertStep.done,
        ticket: ticket,
        clearPending: true,
      );
      _say(
        ChatRole.success,
        ticket.isEmpty
            ? 'Alerte envoyée. L’équipe GANXÔ vous répondra dans l’application.'
            : 'Alerte envoyée. Votre numéro de suivi : $ticket. L’équipe GANXÔ vous '
                  'répondra dans l’application, dans « Mes alertes ».',
      );
    } on ApiException catch (e) {
      if (e.isRetryable) {
        state = state.copy(step: AlertStep.queued, error: e.displayMessage);
        _say(
          ChatRole.bot,
          'L’alerte n’a pas pu partir pour le moment (${e.displayMessage}). Elle est '
          'conservée sur votre téléphone, de façon chiffrée. Vous pouvez réessayer '
          'maintenant ; elle sera aussi renvoyée à la prochaine ouverture de l’application.',
        );
      } else {
        // Refus définitif (validation...) : on retire l'action et on laisse corriger.
        await queue.remove(pending.id);
        ref.invalidate(pendingAlertsProvider);
        final detail = e.fieldErrors.values.expand((l) => l).join(' ');
        state = state.copy(
          step: AlertStep.confirm,
          error: detail.isNotEmpty ? detail : e.displayMessage,
          clearPending: true,
        );
        _say(ChatRole.bot, 'Le service a refusé l’alerte : ${state.error}');
      }
    }
  }
}

final alertChatProvider = NotifierProvider<AlertChatController, AlertChatState>(
  AlertChatController.new,
);
