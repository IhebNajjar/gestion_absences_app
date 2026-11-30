class Presence {
  final String id;
  final String seanceId;
  final String etudiantId;
  final String? etudiantName;
  final String status; // 'present', 'absent', 'retard', 'justifie'
  final String declarationType; // 'auto_declare', 'enseignant', 'admin'
  final DateTime declaredAt;
  final DateTime? validatedAt;
  final String? validatedBy;

  // Enriched fields used by the UI when a presence is joined with its session.
  final String? matiereCode;
  final String? matiereLabel;
  final String? classCode;
  final String? salle;
  final String? enseignantName;
  final DateTime? seanceDate;
  final String? heureDebut;
  final String? heureFin;

  Presence({
    required this.id,
    required this.seanceId,
    required this.etudiantId,
    this.etudiantName,
    this.status = 'absent',
    this.declarationType = 'enseignant',
    required this.declaredAt,
    this.validatedAt,
    this.validatedBy,
    this.matiereCode,
    this.matiereLabel,
    this.classCode,
    this.salle,
    this.enseignantName,
    this.seanceDate,
    this.heureDebut,
    this.heureFin,
  });

  bool get isPresent => status == 'present';
  bool get isAbsent => status == 'absent';
  bool get isLate => status == 'retard';
  bool get isExcused => status == 'justifie';
  bool get isAttended => isPresent || isLate || isExcused;
  bool get isSelfDeclared => declarationType == 'auto_declare';
  bool get isPendingValidation => isSelfDeclared && validatedAt == null;

  String get statusLabel {
    switch (status) {
      case 'present':
        return 'Present';
      case 'retard':
        return 'Late';
      case 'justifie':
        return 'Excused';
      default:
        return 'Absent';
    }
  }

  String get declarationLabel {
    switch (declarationType) {
      case 'auto_declare':
        return 'Self-declared';
      case 'admin':
        return 'Administration';
      default:
        return 'Teacher roll call';
    }
  }

  Presence copyWith({
    String? status,
    String? declarationType,
    DateTime? validatedAt,
    String? validatedBy,
    bool clearValidation = false,
  }) {
    return Presence(
      id: id,
      seanceId: seanceId,
      etudiantId: etudiantId,
      etudiantName: etudiantName,
      status: status ?? this.status,
      declarationType: declarationType ?? this.declarationType,
      declaredAt: declaredAt,
      validatedAt: clearValidation ? null : (validatedAt ?? this.validatedAt),
      validatedBy: clearValidation ? null : (validatedBy ?? this.validatedBy),
      matiereCode: matiereCode,
      matiereLabel: matiereLabel,
      classCode: classCode,
      salle: salle,
      enseignantName: enseignantName,
      seanceDate: seanceDate,
      heureDebut: heureDebut,
      heureFin: heureFin,
    );
  }

  factory Presence.fromMap(Map<String, dynamic> map) {
    final etudiant = map['etudiant'];
    final seance = map['seances'];
    final matieres = seance is Map ? seance['matieres'] : null;
    final classes = seance is Map ? seance['classes'] : null;
    final teacher = seance is Map ? seance['enseignant'] : null;
    return Presence(
      id: map['id']?.toString() ?? '',
      seanceId: map['seance_id']?.toString() ?? '',
      etudiantId: map['etudiant_id']?.toString() ?? '',
      etudiantName: etudiant is Map
          ? etudiant['full_name']?.toString()
          : map['etudiant_name']?.toString(),
      status: map['status']?.toString() ?? 'absent',
      declarationType: map['declaration_type']?.toString() ?? 'enseignant',
      declaredAt:
          DateTime.tryParse(map['declared_at']?.toString() ?? '') ??
              DateTime.now(),
      validatedAt: map['validated_at'] != null
          ? DateTime.tryParse(map['validated_at'].toString())
          : null,
      validatedBy: map['validated_by']?.toString(),
      matiereCode: matieres is Map
          ? matieres['code']?.toString()
          : seance is Map
              ? seance['matiere_code']?.toString()
              : null,
      matiereLabel: matieres is Map
          ? matieres['label']?.toString()
          : seance is Map
              ? seance['matiere_label']?.toString()
              : null,
      classCode: classes is Map
          ? classes['code']?.toString()
          : seance is Map
              ? seance['class_code']?.toString()
              : null,
      salle: seance is Map ? seance['salle']?.toString() : null,
      enseignantName: teacher is Map
          ? teacher['full_name']?.toString()
          : seance is Map
              ? seance['enseignant_name']?.toString()
              : null,
      seanceDate: seance is Map
          ? DateTime.tryParse(seance['date_seance']?.toString() ?? '')
          : null,
      heureDebut: seance is Map
          ? _shortTime(seance['heure_debut']?.toString())
          : null,
      heureFin:
          seance is Map ? _shortTime(seance['heure_fin']?.toString()) : null,
    );
  }

  static String? _shortTime(String? value) {
    if (value == null) return null;
    return value.length >= 5 ? value.substring(0, 5) : value;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'seance_id': seanceId,
      'etudiant_id': etudiantId,
      'status': status,
      'declaration_type': declarationType,
      'declared_at': declaredAt.toIso8601String(),
      'validated_at': validatedAt?.toIso8601String(),
      'validated_by': validatedBy,
    };
  }
}
