/// Motifs de signalement acceptés par l'API (liste fermée).
class ReportReason {
  const ReportReason(this.code, this.label, this.hint);
  final String code;
  final String label;
  final String hint;
}

const reportReasons = [
  ReportReason('harassment', 'Harcèlement', 'Messages insistants, intimidation, menaces'),
  ReportReason('hate', 'Haine', 'Propos discriminatoires, homophobes, transphobes ou racistes'),
  ReportReason('violence', 'Violence', 'Violence, incitation à la violence, mise en danger'),
  ReportReason('sexual', 'Contenu sexuel', 'Contenu sexuel non désiré ou inapproprié'),
  ReportReason('spam', 'Spam', 'Publicité, arnaque, messages répétés'),
  ReportReason('impersonation', 'Usurpation d’identité', 'Fait semblant d’être une autre personne'),
  ReportReason('other', 'Autre', 'Un autre problème'),
];

const reportDetailsMax = 500;
