class Matiere {
  final String id;
  final String code;
  final String label;
  final int coefficient;
  final int maxAbsencesAllowed;

  Matiere({
    required this.id,
    required this.code,
    required this.label,
    this.coefficient = 1,
    this.maxAbsencesAllowed = 3,
  });

  factory Matiere.fromMap(Map<String, dynamic> map) {
    return Matiere(
      id: map['id']?.toString() ?? '',
      code: map['code']?.toString() ?? '',
      label: map['label']?.toString() ?? '',
      coefficient: (map['coefficient'] as num?)?.toInt() ?? 1,
      maxAbsencesAllowed: (map['max_absences_allowed'] as num?)?.toInt() ?? 3,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'code': code,
      'label': label,
      'coefficient': coefficient,
      'max_absences_allowed': maxAbsencesAllowed,
    };
  }
}
