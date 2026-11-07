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
  });

  bool get isPresent => status == 'present';
  bool get isAbsent => status == 'absent';
  bool get isLate => status == 'retard';
  bool get isExcused => status == 'justifie';

  factory Presence.fromMap(Map<String, dynamic> map) {
    return Presence(
      id: map['id']?.toString() ?? '',
      seanceId: map['seance_id']?.toString() ?? '',
      etudiantId: map['etudiant_id']?.toString() ?? '',
      etudiantName: map['etudiant'] != null && map['etudiant'] is Map
          ? map['etudiant']['full_name']?.toString()
          : map['etudiant_name']?.toString(),
      status: map['status']?.toString() ?? 'absent',
      declarationType: map['declaration_type']?.toString() ?? 'enseignant',
      declaredAt: DateTime.tryParse(map['declared_at']?.toString() ?? '') ?? DateTime.now(),
      validatedAt: map['validated_at'] != null ? DateTime.tryParse(map['validated_at'].toString()) : null,
      validatedBy: map['validated_by']?.toString(),
    );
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
