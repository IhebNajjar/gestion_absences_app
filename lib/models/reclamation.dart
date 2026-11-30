class Reclamation {
  final String id;
  final String presenceId;
  final String etudiantId;
  final String? etudiantName;
  final String? matiereLabel;
  final DateTime? dateSeance;
  final String motif;
  final String? pieceJointeUrl;
  final String status; // 'en_attente', 'avis_enseignant', 'validee', 'rejetee'
  final String? avisEnseignant;
  final String? decisionDirecteur;
  final DateTime createdAt;
  final DateTime? resolvedAt;

  Reclamation({
    required this.id,
    required this.presenceId,
    required this.etudiantId,
    this.etudiantName,
    this.matiereLabel,
    this.dateSeance,
    required this.motif,
    this.pieceJointeUrl,
    this.status = 'en_attente',
    this.avisEnseignant,
    this.decisionDirecteur,
    required this.createdAt,
    this.resolvedAt,
  });

  bool get isPending => status == 'en_attente';
  bool get hasTeacherOpinion => status == 'avis_enseignant';
  bool get isAccepted => status == 'validee';
  bool get isRejected => status == 'rejetee';
  bool get isResolved => isAccepted || isRejected;
  bool get isAwaitingDirector => isPending || hasTeacherOpinion;

  String get statusLabel {
    switch (status) {
      case 'avis_enseignant':
        return 'Teacher review sent';
      case 'validee':
        return 'Approved';
      case 'rejetee':
        return 'Rejected';
      default:
        return 'Awaiting review';
    }
  }

  Reclamation copyWith({
    String? status,
    String? avisEnseignant,
    String? decisionDirecteur,
    DateTime? resolvedAt,
  }) {
    return Reclamation(
      id: id,
      presenceId: presenceId,
      etudiantId: etudiantId,
      etudiantName: etudiantName,
      matiereLabel: matiereLabel,
      dateSeance: dateSeance,
      motif: motif,
      pieceJointeUrl: pieceJointeUrl,
      status: status ?? this.status,
      avisEnseignant: avisEnseignant ?? this.avisEnseignant,
      decisionDirecteur: decisionDirecteur ?? this.decisionDirecteur,
      createdAt: createdAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }

  factory Reclamation.fromMap(Map<String, dynamic> map) {
    final etudiant = map['etudiant'];
    return Reclamation(
      id: map['id']?.toString() ?? '',
      presenceId: map['presence_id']?.toString() ?? '',
      etudiantId: map['etudiant_id']?.toString() ?? '',
      etudiantName: etudiant is Map
          ? etudiant['full_name']?.toString()
          : map['etudiant_name']?.toString(),
      matiereLabel: map['matiere_label']?.toString(),
      dateSeance: map['date_seance'] != null
          ? DateTime.tryParse(map['date_seance'].toString())
          : null,
      motif: map['motif']?.toString() ?? '',
      pieceJointeUrl: map['piece_jointe_url']?.toString(),
      status: map['status']?.toString() ?? 'en_attente',
      avisEnseignant: map['avis_enseignant']?.toString(),
      decisionDirecteur: map['decision_directeur']?.toString(),
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
              DateTime.now(),
      resolvedAt: map['resolved_at'] != null
          ? DateTime.tryParse(map['resolved_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'presence_id': presenceId,
      'etudiant_id': etudiantId,
      'motif': motif,
      'piece_jointe_url': pieceJointeUrl,
      'status': status,
      'avis_enseignant': avisEnseignant,
      'decision_directeur': decisionDirecteur,
      'created_at': createdAt.toIso8601String(),
      'resolved_at': resolvedAt?.toIso8601String(),
    };
  }
}
