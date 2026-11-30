/// A single immutable entry in the institutional audit trail.
///
/// Every meaningful action performed in EduPresence is recorded here so that
/// the director can reconstruct who did what, when, and on which record.
class AuditLog {
  final String id;
  final String action;
  final String actorName;
  final String actorRole;
  final String description;
  final String category; // 'attendance', 'claims', 'declarations', 'system'
  final String targetTable;
  final String? targetId;
  final DateTime createdAt;

  AuditLog({
    required this.id,
    required this.action,
    required this.actorName,
    required this.actorRole,
    required this.description,
    required this.category,
    this.targetTable = 'presences',
    this.targetId,
    required this.createdAt,
  });

  String get actionLabel {
    switch (action) {
      case 'SELF_DECLARATION':
        return 'Self-declaration recorded';
      case 'ABSENCE_NOTICE':
        return 'Absence notice submitted';
      case 'ROLL_CALL_VALIDATED':
        return 'Roll call validated';
      case 'DECLARATION_OPENED':
        return 'Self-declaration opened';
      case 'DECLARATION_CLOSED':
        return 'Self-declaration closed';
      case 'PRESENCE_CORRECTED':
        return 'Attendance corrected';
      case 'PRESENCE_VALIDATED':
        return 'Self-declaration validated';
      case 'CLAIM_SUBMITTED':
        return 'Claim submitted';
      case 'TEACHER_OPINION':
        return 'Teacher review submitted';
      case 'DIRECTOR_DECISION':
        return 'Director decision issued';
      case 'SIGN_IN':
        return 'User signed in';
      case 'SIGN_OUT':
        return 'User signed out';
      case 'ROLE_SWITCH':
        return 'Demo role switched';
      case 'SESSION_STATUS':
        return 'Session status changed';
      default:
        return action;
    }
  }

  factory AuditLog.fromMap(Map<String, dynamic> map) {
    final newValues = map['new_values'];
    final details = newValues is Map ? newValues : const <String, dynamic>{};
    return AuditLog(
      id: map['id']?.toString() ?? '',
      action: map['action']?.toString() ?? 'ACTION',
      actorName: map['actor_name']?.toString() ??
          map['user_email']?.toString() ??
          'System',
      actorRole:
          map['actor_role']?.toString() ?? details['actor_role']?.toString() ?? 'system',
      description: map['description']?.toString() ??
          details['description']?.toString() ??
          '',
      category:
          map['category']?.toString() ?? details['category']?.toString() ?? 'system',
      targetTable: map['target_table']?.toString() ?? 'presences',
      targetId: map['target_id']?.toString(),
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
              DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'action': action,
      'actor_name': actorName,
      'actor_role': actorRole,
      'description': description,
      'category': category,
      'target_table': targetTable,
      'target_id': targetId,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
