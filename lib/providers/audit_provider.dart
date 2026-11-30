import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/audit_log.dart';
import '../models/user_profile.dart';
import '../services/supabase_service.dart';

/// Keeps the auditable event trail in memory and mirrors it to Supabase when
/// the backend is available.
class AuditProvider extends ChangeNotifier {
  final SupabaseService _service;
  List<AuditLog> _logs = [];
  bool _isLoading = false;
  static const _uuid = Uuid();

  AuditProvider({SupabaseService? service})
      : _service = service ?? SupabaseService();

  List<AuditLog> get logs => List.unmodifiable(_logs);
  bool get isLoading => _isLoading;

  Future<void> loadAuditLogs() async {
    _isLoading = true;
    notifyListeners();
    try {
      _logs = await _service.getAuditLogs();
    } catch (e) {
      debugPrint('Error loading audit logs: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Records an audit entry immediately in the UI, then persists it.
  void log({
    required UserProfile actor,
    required String action,
    required String description,
    required String category,
    String targetTable = 'presences',
    String? targetId,
  }) {
    final entry = AuditLog(
      id: _uuid.v4(),
      action: action,
      actorName: actor.fullName,
      actorRole: actor.role,
      description: description,
      category: category,
      targetTable: targetTable,
      targetId: targetId,
      createdAt: DateTime.now(),
    );
    _logs.insert(0, entry);
    notifyListeners();
    unawaited(_service.recordAudit(entry));
  }

  List<AuditLog> byCategory(String? category) {
    if (category == null || category == 'all') return logs;
    return _logs.where((log) => log.category == category).toList();
  }
}
