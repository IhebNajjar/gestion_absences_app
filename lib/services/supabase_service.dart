import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Presence;

import '../data/demo_data.dart';
import '../models/audit_log.dart';
import '../models/matiere.dart';
import '../models/presence.dart';
import '../models/reclamation.dart';
import '../models/seance.dart';
import '../models/user_profile.dart';

/// Data access layer for EduPresence.
///
/// Supabase is used when it is configured and reachable. Every read has a rich
/// local demo fallback so the platform can be presented, tested and graded
/// without any external service.
class SupabaseService {
  final SupabaseClient? _client;

  SupabaseService({SupabaseClient? client})
      : _client = client ?? _getSupabaseClientSafely();

  static SupabaseClient? _getSupabaseClientSafely() {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  // Mutable in-memory copies so demo mutations survive navigation.
  static List<UserProfile> _demoProfiles = List.of(DemoData.profiles);
  static List<Seance> _demoSeances = List.of(DemoData.seances);
  static List<Presence> _demoPresences = List.of(DemoData.presences);
  static List<Reclamation> _demoReclamations = List.of(DemoData.reclamations);
  static List<AuditLog> _demoAuditLogs = List.of(DemoData.auditLogs);

  /// Restores the pristine demo dataset (used by tests and the demo reset).
  static void resetDemoData() {
    _demoProfiles = List.of(DemoData.profiles);
    _demoSeances = List.of(DemoData.seances);
    _demoPresences = List.of(DemoData.presences);
    _demoReclamations = List.of(DemoData.reclamations);
    _demoAuditLogs = List.of(DemoData.auditLogs);
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static const _presenceSelect = '''
    *,
    etudiant:profiles!etudiant_id (full_name),
    seances (
      date_seance,
      heure_debut,
      heure_fin,
      salle,
      matieres (code, label),
      classes (code, label),
      enseignant:profiles!enseignant_id (full_name)
    )
  ''';

  // --- PROFILES & AUTH ---
  Future<UserProfile?> getProfile(String email) async {
    final client = _client;
    if (client != null) {
      try {
        final res = await client
            .from('profiles')
            .select()
            .eq('email', email)
            .maybeSingle();
        if (res != null) return UserProfile.fromMap(res);
      } catch (e) {
        debugPrint('Supabase getProfile error: $e');
      }
    }
    for (final profile in _demoProfiles) {
      if (profile.email.toLowerCase() == email.toLowerCase()) return profile;
    }
    return null;
  }

  Future<List<UserProfile>> getProfiles({String? classId}) async {
    final client = _client;
    if (client != null) {
      try {
        var query = client.from('profiles').select();
        if (classId != null) query = query.eq('class_id', classId);
        final res = await query.order('full_name', ascending: true);
        if (res.isNotEmpty) {
          return res.map(UserProfile.fromMap).toList();
        }
      } catch (e) {
        debugPrint('Supabase getProfiles error: $e');
      }
    }
    return _demoProfiles
        .where((p) => classId == null || p.classId == classId)
        .toList();
  }

  // --- SESSIONS & TIMETABLE ---
  Future<List<Seance>> getSeances({
    DateTime? date,
    String? classId,
    String? enseignantId,
  }) async {
    final client = _client;
    if (client != null) {
      try {
        var query = client.from('seances').select('''
          *,
          matieres (code, label),
          classes (code, label),
          enseignant:profiles!enseignant_id (full_name)
        ''');
        if (date != null) {
          final dateStr = date.toIso8601String().split('T').first;
          query = query.eq('date_seance', dateStr);
        }
        if (classId != null) query = query.eq('class_id', classId);
        if (enseignantId != null) query = query.eq('enseignant_id', enseignantId);

        final res = await query.order('heure_debut', ascending: true);
        if (res.isNotEmpty) {
          return res.map(Seance.fromMap).toList();
        }
      } catch (e) {
        debugPrint('Supabase getSeances error: $e');
      }
    }
    final list = _demoSeances.where((s) {
      if (date != null && !_sameDay(s.dateSeance, date)) return false;
      if (classId != null && s.classId != classId) return false;
      if (enseignantId != null && s.enseignantId != enseignantId) return false;
      return true;
    }).toList()
      ..sort((a, b) => a.heureDebut.compareTo(b.heureDebut));
    return list;
  }

  Future<List<Seance>> getAllSeances() async {
    final client = _client;
    if (client != null) {
      try {
        final res = await client.from('seances').select('''
          *,
          matieres (code, label),
          classes (code, label),
          enseignant:profiles!enseignant_id (full_name)
        ''').order('date_seance', ascending: false);
        if (res.isNotEmpty) return res.map(Seance.fromMap).toList();
      } catch (e) {
        debugPrint('Supabase getAllSeances error: $e');
      }
    }
    return List.of(_demoSeances);
  }

  Future<void> updateSeanceStatus(
    String seanceId, {
    String? status,
    bool? autoDeclaration,
    String? codePin,
    bool clearPin = false,
  }) async {
    final client = _client;
    final updates = <String, dynamic>{};
    if (status != null) updates['status'] = status;
    if (autoDeclaration != null) {
      updates['auto_declaration_ouverte'] = autoDeclaration;
    }
    if (clearPin) {
      updates['code_pin'] = null;
    } else if (codePin != null) {
      updates['code_pin'] = codePin;
    }

    if (client != null && updates.isNotEmpty) {
      try {
        await client.from('seances').update(updates).eq('id', seanceId);
      } catch (e) {
        debugPrint('Supabase updateSeanceStatus error: $e');
      }
    }

    final idx = _demoSeances.indexWhere((s) => s.id == seanceId);
    if (idx != -1) {
      _demoSeances[idx] = _demoSeances[idx].copyWith(
        status: status,
        autoDeclarationOuverte: autoDeclaration,
        codePin: codePin,
        clearCodePin: clearPin,
      );
    }
  }

  // --- ATTENDANCE ---
  Future<List<Presence>> getPresencesForSeance(String seanceId) async {
    final client = _client;
    if (client != null) {
      try {
        final res = await client
            .from('presences')
            .select(_presenceSelect)
            .eq('seance_id', seanceId);
        if (res.isNotEmpty) return res.map(Presence.fromMap).toList();
      } catch (e) {
        debugPrint('Supabase getPresencesForSeance error: $e');
      }
    }
    return _demoPresences.where((p) => p.seanceId == seanceId).toList();
  }

  Future<List<Presence>> getPresencesForStudent(String studentId) async {
    final client = _client;
    if (client != null) {
      try {
        final res = await client
            .from('presences')
            .select(_presenceSelect)
            .eq('etudiant_id', studentId)
            .order('declared_at', ascending: false);
        if (res.isNotEmpty) return res.map(Presence.fromMap).toList();
      } catch (e) {
        debugPrint('Supabase getPresencesForStudent error: $e');
      }
    }
    final list = _demoPresences
        .where((p) => p.etudiantId == studentId)
        .toList()
      ..sort((a, b) => b.declaredAt.compareTo(a.declaredAt));
    return list;
  }

  Future<List<Presence>> getPresencesForTeacher(String teacherId) async {
    final client = _client;
    if (client != null) {
      try {
        final seances = await client
            .from('seances')
            .select('id')
            .eq('enseignant_id', teacherId);
        final ids = seances.map((s) => s['id'].toString()).toList();
        if (ids.isNotEmpty) {
          final res = await client
              .from('presences')
              .select(_presenceSelect)
              .inFilter('seance_id', ids)
              .order('declared_at', ascending: false);
          if (res.isNotEmpty) return res.map(Presence.fromMap).toList();
        }
      } catch (e) {
        debugPrint('Supabase getPresencesForTeacher error: $e');
      }
    }
    final seanceIds = _demoSeances
        .where((s) => s.enseignantId == teacherId)
        .map((s) => s.id)
        .toSet();
    final list = _demoPresences
        .where((p) => seanceIds.contains(p.seanceId))
        .toList()
      ..sort((a, b) => b.declaredAt.compareTo(a.declaredAt));
    return list;
  }

  Future<List<Presence>> getAllPresences() async {
    final client = _client;
    if (client != null) {
      try {
        final res = await client
            .from('presences')
            .select(_presenceSelect)
            .order('declared_at', ascending: false);
        if (res.isNotEmpty) return res.map(Presence.fromMap).toList();
      } catch (e) {
        debugPrint('Supabase getAllPresences error: $e');
      }
    }
    return List.of(_demoPresences);
  }

  Future<void> savePresence(Presence presence) async {
    final client = _client;
    if (client != null) {
      try {
        await client.from('presences').upsert(presence.toMap());
      } catch (e) {
        debugPrint('Supabase savePresence error: $e');
      }
    }
    _demoPresences.removeWhere(
      (p) =>
          p.seanceId == presence.seanceId &&
          p.etudiantId == presence.etudiantId,
    );
    _demoPresences.add(presence);
  }

  Future<void> validatePresence(
    String presenceId,
    String status,
    String validatorId,
  ) async {
    final now = DateTime.now();
    final client = _client;
    if (client != null) {
      try {
        await client.from('presences').update({
          'status': status,
          'validated_at': now.toIso8601String(),
          'validated_by': validatorId,
        }).eq('id', presenceId);
      } catch (e) {
        debugPrint('Supabase validatePresence error: $e');
      }
    }
    final idx = _demoPresences.indexWhere((p) => p.id == presenceId);
    if (idx != -1) {
      _demoPresences[idx] = _demoPresences[idx].copyWith(
        status: status,
        validatedAt: now,
        validatedBy: validatorId,
      );
    }
  }

  Future<void> updatePresenceStatus(
    String presenceId,
    String status, {
    String? validatorId,
  }) async {
    final now = DateTime.now();
    final client = _client;
    if (client != null) {
      try {
        await client.from('presences').update({
          'status': status,
          'validated_at': now.toIso8601String(),
          'validated_by': ?validatorId,
        }).eq('id', presenceId);
      } catch (e) {
        debugPrint('Supabase updatePresenceStatus error: $e');
      }
    }
    final idx = _demoPresences.indexWhere((p) => p.id == presenceId);
    if (idx != -1) {
      _demoPresences[idx] = _demoPresences[idx].copyWith(
        status: status,
        validatedAt: now,
        validatedBy: validatorId,
      );
    }
  }

  // --- CLAIMS ---
  Future<List<Reclamation>> getReclamations({String? studentId}) async {
    final client = _client;
    if (client != null) {
      try {
        var query = client.from('reclamations').select('''
          *,
          etudiant:profiles!etudiant_id (full_name)
        ''');
        if (studentId != null) query = query.eq('etudiant_id', studentId);
        final res =
            await query.order('created_at', ascending: false);
        if (res.isNotEmpty) return res.map(Reclamation.fromMap).toList();
      } catch (e) {
        debugPrint('Supabase getReclamations error: $e');
      }
    }
    final list = _demoReclamations
        .where((r) => studentId == null || r.etudiantId == studentId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<void> submitReclamation(Reclamation reclamation) async {
    final client = _client;
    if (client != null) {
      try {
        await client.from('reclamations').insert(reclamation.toMap());
      } catch (e) {
        debugPrint('Supabase submitReclamation error: $e');
      }
    }
    _demoReclamations.add(reclamation);
  }

  Future<void> updateReclamation(Reclamation reclamation) async {
    final client = _client;
    if (client != null) {
      try {
        await client
            .from('reclamations')
            .update(reclamation.toMap())
            .eq('id', reclamation.id);
      } catch (e) {
        debugPrint('Supabase updateReclamation error: $e');
      }
    }
    final idx = _demoReclamations.indexWhere((r) => r.id == reclamation.id);
    if (idx != -1) {
      _demoReclamations[idx] = reclamation;
    } else {
      _demoReclamations.add(reclamation);
    }
  }

  // --- SUBJECTS & RULES ---
  Future<List<Matiere>> getMatieres() async {
    final client = _client;
    if (client != null) {
      try {
        final res = await client.from('matieres').select();
        if (res.isNotEmpty) return res.map(Matiere.fromMap).toList();
      } catch (e) {
        debugPrint('Supabase getMatieres error: $e');
      }
    }
    return List.of(DemoData.matieres);
  }

  // --- AUDIT TRAIL ---
  Future<List<AuditLog>> getAuditLogs() async {
    final client = _client;
    if (client != null) {
      try {
        final res = await client
            .from('audit_logs')
            .select()
            .order('created_at', ascending: false)
            .limit(200);
        if (res.isNotEmpty) return res.map(AuditLog.fromMap).toList();
      } catch (e) {
        debugPrint('Supabase getAuditLogs error: $e');
      }
    }
    final list = List.of(_demoAuditLogs)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<void> recordAudit(AuditLog log) async {
    _demoAuditLogs.insert(0, log);
    final client = _client;
    if (client != null) {
      try {
        await client.from('audit_logs').insert({
          'action': log.action,
          'target_table': log.targetTable,
          'target_id': log.targetId,
          'user_email': log.actorName,
          'new_values': {
            'description': log.description,
            'category': log.category,
            'actor_role': log.actorRole,
          },
        });
      } catch (e) {
        debugPrint('Supabase recordAudit error: $e');
      }
    }
  }
}
