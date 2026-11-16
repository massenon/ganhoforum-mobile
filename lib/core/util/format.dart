/// Temps relatif en français (« il y a 5 min »).
String relativeTime(DateTime? t, {DateTime? now}) {
  if (t == null) return '';
  final n = now ?? DateTime.now();
  final d = n.difference(t);
  if (d.inSeconds < 45) return 'à l’instant';
  if (d.inMinutes < 60) {
    final m = d.inMinutes < 1 ? 1 : d.inMinutes;
    return 'il y a $m min';
  }
  if (d.inHours < 24) return 'il y a ${d.inHours} h';
  if (d.inDays == 1) return 'hier';
  if (d.inDays < 7) return 'il y a ${d.inDays} j';
  return dateFr(t);
}

const _mois = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];

String dateFr(DateTime t) => '${t.day} ${_mois[t.month - 1]} ${t.year}';

String dateTimeFr(DateTime t) {
  final h = t.hour.toString().padLeft(2, '0');
  final m = t.minute.toString().padLeft(2, '0');
  return '${dateFr(t)} à $h h $m';
}

/// Pluriel simple : `plural(2, 'case')` -> « 2 cases ».
String plural(int n, String one, [String? many]) =>
    '$n ${n > 1 ? (many ?? '${one}s') : one}';

bool looksLikeEmail(String s) => RegExp(r'^\S+@\S+\.\S+$').hasMatch(s.trim());
