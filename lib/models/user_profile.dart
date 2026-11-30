class UserProfile {
  final String id;
  final String email;
  final String fullName;
  final String role; // 'etudiant', 'enseignant', 'directeur'
  final String? classId;
  final String? avatarUrl;

  UserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    this.classId,
    this.avatarUrl,
  });

  bool get isStudent => role == 'etudiant';
  bool get isTeacher => role == 'enseignant';
  bool get isDirector => role == 'directeur';

  /// First name without an academic or civil title, used for greetings.
  String get firstName {
    const titles = {
      'pr.',
      'pr',
      'prof.',
      'prof',
      'dr.',
      'dr',
      'mr.',
      'mr',
      'mrs.',
      'mrs',
      'ms.',
      'ms',
    };
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    final names = parts
        .where((part) => !titles.contains(part.toLowerCase()))
        .toList();
    if (names.isNotEmpty) return names.first;
    return parts.isEmpty ? fullName : parts.first;
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      fullName: map['full_name']?.toString() ?? '',
      role: map['role']?.toString() ?? 'etudiant',
      classId: map['class_id']?.toString(),
      avatarUrl: map['avatar_url']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'email': email,
      'full_name': fullName,
      'role': role,
      'class_id': classId,
      'avatar_url': avatarUrl,
    };
  }
}
