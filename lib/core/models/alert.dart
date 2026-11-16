String _str(Object? v) => v == null ? '' : '$v';
int _int(Object? v, [int d = 0]) =>
    v is num ? v.toInt() : (int.tryParse('$v') ?? d);

class AlertCategory {
  const AlertCategory(this.id, this.name);
  final int id;
  final String name;
}

class AlertConfig {
  const AlertConfig({
    required this.ok,
    required this.categories,
    this.descMin = 10,
    this.descMax = 4000,
    this.subjectMax = 100,
  });

  final bool ok;
  final List<AlertCategory> categories;
  final int descMin;
  final int descMax;
  final int subjectMax;

  factory AlertConfig.fromJson(Map<String, dynamic> j) => AlertConfig(
    ok: j['ok'] != false,
    categories: j['categories'] is List
        ? [
            for (final c in j['categories'] as List)
              if (c is Map) AlertCategory(_int(c['id']), _str(c['name'])),
          ]
        : const [],
    descMin: _int(j['desc_min'], 10),
    descMax: _int(j['desc_max'], 4000),
    subjectMax: _int(j['subject_max'], 100),
  );
}

class AlertSummary {
  const AlertSummary(this.ticket, this.createdAt);
  final String ticket;
  final DateTime createdAt;

  factory AlertSummary.fromJson(Map<String, dynamic> j) => AlertSummary(
    _str(j['ticket']),
    DateTime.fromMillisecondsSinceEpoch(_int(j['created_at']) * 1000),
  );
}

class AlertMessage {
  const AlertMessage({required this.fromTeam, required this.text, this.at});
  final bool fromTeam;
  final String text;
  final DateTime? at;

  factory AlertMessage.fromJson(Map<String, dynamic> j) => AlertMessage(
    fromTeam: j['from'] == 'team',
    text: _str(j['text']),
    at: DateTime.tryParse(_str(j['at']))?.toLocal(),
  );
}

class AlertThread {
  const AlertThread({
    required this.ticket,
    required this.status,
    required this.closed,
    required this.messages,
  });
  final String ticket;
  final String status;
  final bool closed;
  final List<AlertMessage> messages;

  factory AlertThread.fromJson(Map<String, dynamic> j) => AlertThread(
    ticket: _str(j['ticket']),
    status: _str(j['status']),
    closed: j['closed'] == true,
    messages: j['messages'] is List
        ? [
            for (final m in j['messages'] as List)
              if (m is Map) AlertMessage.fromJson(Map<String, dynamic>.from(m)),
          ]
        : const [],
  );
}
