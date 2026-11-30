import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../models/presence.dart';
import '../models/seance.dart';
import '../models/user_profile.dart';
import '../services/supabase_service.dart';

class AttendanceProvider extends ChangeNotifier {
  final SupabaseService _service;
  List<Presence> _seancePresences = [];
  List<Presence> _studentPresences = [];
  List<Presence> _teacherPresences = [];
  bool _isLoading = false;
  static const _uuid = Uuid();

  AttendanceProvider({SupabaseService? service})
      : _service = service ?? SupabaseService();

  List<Presence> get seancePresences => _seancePresences;
  List<Presence> get studentPresences => _studentPresences;
  List<Presence> get teacherPresences => _teacherPresences;
  bool get isLoading => _isLoading;

  int get totalSessions => _studentPresences.length;
  int get totalPresent => _studentPresences.where((p) => p.isPresent).length;
  int get totalAbsent => _studentPresences.where((p) => p.isAbsent).length;
  int get totalLate => _studentPresences.where((p) => p.isLate).length;
  int get totalExcused => _studentPresences.where((p) => p.isExcused).length;
  int get totalAttended => _studentPresences.where((p) => p.isAttended).length;

  double get attendanceRate {
    if (totalSessions == 0) return 100.0;
    return (totalAttended / totalSessions) * 100.0;
  }

  List<Presence> get absenceRecords =>
      _studentPresences.where((p) => p.isAbsent).toList();

  List<Presence> get pendingDeclarations =>
      _teacherPresences.where((p) => p.isPendingValidation).toList();

  bool isAtRisk(int maxAbsences) => totalAbsent >= maxAbsences;

  Future<void> loadPresencesForSeance(String seanceId) async {
    _isLoading = true;
    notifyListeners();
    try {
      _seancePresences = await _service.getPresencesForSeance(seanceId);
    } catch (e) {
      debugPrint('Error loading seance presences: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadPresencesForStudent(String studentId) async {
    _isLoading = true;
    notifyListeners();
    try {
      _studentPresences =
          await _service.getPresencesForStudent(studentId);
    } catch (e) {
      debugPrint('Error loading student presences: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadPresencesForTeacher(String teacherId) async {
    _isLoading = true;
    notifyListeners();
    try {
      _teacherPresences =
          await _service.getPresencesForTeacher(teacherId);
    } catch (e) {
      debugPrint('Error loading teacher presences: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Student self-declaration with a session PIN.
  Future<bool> autoDeclarePresence(
    Seance seance,
    UserProfile student, {
    String? pinEntered,
  }) async {
    if (!seance.autoDeclarationOuverte) return false;

    if (seance.codePin != null &&
        seance.codePin!.isNotEmpty &&
        pinEntered != seance.codePin) {
      return false;
    }

    final existing = await _findPresence(seance.id, student.id);
    if (existing != null) {
      return existing.isSelfDeclared && existing.isPresent;
    }

    final newPresence = Presence(
      id: _uuid.v4(),
      seanceId: seance.id,
      etudiantId: student.id,
      etudiantName: student.fullName,
      status: 'present',
      declarationType: 'auto_declare',
      declaredAt: DateTime.now(),
      matiereCode: seance.matiereCode,
      matiereLabel: seance.matiereLabel,
      classCode: seance.classCode,
      salle: seance.salle,
      enseignantName: seance.enseignantName,
      seanceDate: seance.dateSeance,
      heureDebut: seance.heureDebut,
      heureFin: seance.heureFin,
    );

    await _service.savePresence(newPresence);
    await loadPresencesForStudent(student.id);
    return true;
  }

  /// Student declares an anticipated absence before the teacher's roll call.
  Future<Presence?> declareAbsence(
    Seance seance,
    UserProfile student,
  ) async {
    final existing = await _findPresence(seance.id, student.id);
    if (existing != null) return existing;

    final presence = Presence(
      id: _uuid.v4(),
      seanceId: seance.id,
      etudiantId: student.id,
      etudiantName: student.fullName,
      status: 'absent',
      declarationType: 'auto_declare',
      declaredAt: DateTime.now(),
      matiereCode: seance.matiereCode,
      matiereLabel: seance.matiereLabel,
      classCode: seance.classCode,
      salle: seance.salle,
      enseignantName: seance.enseignantName,
      seanceDate: seance.dateSeance,
      heureDebut: seance.heureDebut,
      heureFin: seance.heureFin,
    );

    await _service.savePresence(presence);
    await loadPresencesForStudent(student.id);
    return presence;
  }

  /// Teacher validates or corrects a student declaration.
  Future<void> validatePresence({
    required String presenceId,
    required String status,
    required String validatorId,
    String? seanceId,
    String? studentId,
  }) async {
    await _service.validatePresence(presenceId, status, validatorId);
    if (seanceId != null) await loadPresencesForSeance(seanceId);
    if (studentId != null) await loadPresencesForStudent(studentId);
    await loadPresencesForTeacher(validatorId);
  }

  /// Teacher roll call for a student, deterministic per session/student.
  ///
  /// When the student already self-declared, the existing record is reused so
  /// the declaration history and its identifiers are preserved.
  Future<void> markStudent({
    required String seanceId,
    required String studentId,
    required String studentName,
    required String status,
    required String validatorId,
    Seance? seance,
  }) async {
    final existing = await _findPresence(seanceId, studentId);
    final id = existing?.id ??
        _uuid.v5(
          Namespace.url.value,
          'https://edupresence.dsi31/presence/$seanceId/$studentId',
        );
    final now = DateTime.now();
    final presence = Presence(
      id: id,
      seanceId: seanceId,
      etudiantId: studentId,
      etudiantName: studentName,
      status: status,
      declarationType: existing?.declarationType ?? 'enseignant',
      declaredAt: existing?.declaredAt ?? now,
      validatedAt: now,
      validatedBy: validatorId,
      matiereCode: existing?.matiereCode ?? seance?.matiereCode,
      matiereLabel: existing?.matiereLabel ?? seance?.matiereLabel,
      classCode: existing?.classCode ?? seance?.classCode,
      salle: existing?.salle ?? seance?.salle,
      enseignantName: existing?.enseignantName ?? seance?.enseignantName,
      seanceDate: existing?.seanceDate ?? seance?.dateSeance,
      heureDebut: existing?.heureDebut ?? seance?.heureDebut,
      heureFin: existing?.heureFin ?? seance?.heureFin,
    );

    await _service.savePresence(presence);
    await loadPresencesForSeance(seanceId);
    await loadPresencesForTeacher(validatorId);
  }

  Future<Presence?> _findPresence(String seanceId, String studentId) async {
    final list = await _service.getPresencesForSeance(seanceId);
    for (final presence in list) {
      if (presence.etudiantId == studentId) return presence;
    }
    return null;
  }
}
