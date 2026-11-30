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
  bool get isCancelled => status == 'annulee';
  bool get isUpcoming => status == 'planifiee';

  String get statusLabel {
    switch (status) {
      case 'en_cours':
        return 'In progress';
      case 'terminee':
        return 'Completed';
      case 'annulee':
        return 'Cancelled';
      default:
        return 'Scheduled';
    }
  }

  bool get isToday {
    final now = DateTime.now();
    return dateSeance.year == now.year &&
        dateSeance.month == now.month &&
        dateSeance.day == now.day;
  }

  DateTime get startDateTime => DateTime(
        dateSeance.year,
        dateSeance.month,
        dateSeance.day,
        int.tryParse(heureDebut.split(':').first) ?? 0,
        int.tryParse(heureDebut.split(':').last) ?? 0,
      );

  Seance copyWith({
    String? status,
    bool? autoDeclarationOuverte,
    String? codePin,
    bool clearCodePin = false,
  }) {
    return Seance(
      id: id,
      matiereId: matiereId,
      matiereCode: matiereCode,
      matiereLabel: matiereLabel,
      enseignantId: enseignantId,
      enseignantName: enseignantName,
      classId: classId,
      classCode: classCode,
      dateSeance: dateSeance,
      heureDebut: heureDebut,
      heureFin: heureFin,
      salle: salle,
      status: status ?? this.status,
      autoDeclarationOuverte:
          autoDeclarationOuverte ?? this.autoDeclarationOuverte,
      codePin: clearCodePin ? null : (codePin ?? this.codePin),
    );
  }

  factory Seance.fromMap(Map<String, dynamic> map) {
    final matieres = map['matieres'];
    final classes = map['classes'];
    final enseignant = map['enseignant'];
    final rawStart = map['heure_debut']?.toString() ?? '08:30';
    final rawEnd = map['heure_fin']?.toString() ?? '10:00';
    return Seance(
      id: map['id']?.toString() ?? '',
      matiereId: map['matiere_id']?.toString() ?? '',
      matiereCode: matieres is Map
          ? matieres['code']?.toString()
          : map['matiere_code']?.toString(),
      matiereLabel: matieres is Map
          ? matieres['label']?.toString()
          : map['matiere_label']?.toString(),
      enseignantId: map['enseignant_id']?.toString() ?? '',
      enseignantName: enseignant is Map
          ? enseignant['full_name']?.toString()
          : map['enseignant_name']?.toString(),
      classId: map['class_id']?.toString() ?? '',
      classCode: classes is Map
          ? classes['code']?.toString()
          : map['class_code']?.toString(),
      dateSeance:
          DateTime.tryParse(map['date_seance']?.toString() ?? '') ??
              DateTime.now(),
      heureDebut: rawStart.length >= 5 ? rawStart.substring(0, 5) : rawStart,
      heureFin: rawEnd.length >= 5 ? rawEnd.substring(0, 5) : rawEnd,
      salle: map['salle']?.toString() ?? 'Room',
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
