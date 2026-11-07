class Seance {
  final String id;
  final String matiereId;
  final String? matiereCode;
  final String? matiereLabel;
  final String enseignantId;
  final String? enseignantName;
  final String classId;
  final String? classCode;
  final DateTime dateSeance;
  final String heureDebut;
  final String heureFin;
  final String salle;
  final String status; // 'planifiee', 'en_cours', 'terminee', 'annulee'
  final bool autoDeclarationOuverte;
  final String? codePin;

  Seance({
    required this.id,
    required this.matiereId,
    this.matiereCode,
    this.matiereLabel,
    required this.enseignantId,
    this.enseignantName,
    required this.classId,
    this.classCode,
    required this.dateSeance,
    required this.heureDebut,
    required this.heureFin,
    required this.salle,
    this.status = 'planifiee',
    this.autoDeclarationOuverte = false,
    this.codePin,
  });

  bool get isOngoing => status == 'en_cours';
  bool get isFinished => status == 'terminee';

  factory Seance.fromMap(Map<String, dynamic> map) {
    return Seance(
      id: map['id']?.toString() ?? '',
      matiereId: map['matiere_id']?.toString() ?? '',
      matiereCode: map['matieres'] != null && map['matieres'] is Map
          ? map['matieres']['code']?.toString()
          : map['matiere_code']?.toString(),
      matiereLabel: map['matieres'] != null && map['matieres'] is Map
          ? map['matieres']['label']?.toString()
          : map['matiere_label']?.toString(),
      enseignantId: map['enseignant_id']?.toString() ?? '',
      enseignantName: map['enseignant'] != null && map['enseignant'] is Map
          ? map['enseignant']['full_name']?.toString()
          : map['enseignant_name']?.toString(),
      classId: map['class_id']?.toString() ?? '',
      classCode: map['classes'] != null && map['classes'] is Map
          ? map['classes']['code']?.toString()
          : map['class_code']?.toString(),
      dateSeance: DateTime.tryParse(map['date_seance']?.toString() ?? '') ?? DateTime.now(),
      heureDebut: map['heure_debut']?.toString().substring(0, 5) ?? '08:30',
      heureFin: map['heure_fin']?.toString().substring(0, 5) ?? '10:00',
      salle: map['salle']?.toString() ?? 'Salle',
      status: map['status']?.toString() ?? 'planifiee',
      autoDeclarationOuverte: map['auto_declaration_ouverte'] == true,
      codePin: map['code_pin']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'matiere_id': matiereId,
      'enseignant_id': enseignantId,
      'class_id': classId,
      'date_seance': dateSeance.toIso8601String().split('T').first,
      'heure_debut': heureDebut,
      'heure_fin': heureFin,
      'salle': salle,
      'status': status,
      'auto_declaration_ouverte': autoDeclarationOuverte,
      'code_pin': codePin,
    };
  }
}
