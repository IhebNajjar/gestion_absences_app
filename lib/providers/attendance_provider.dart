import 'package:flutter/material.dart';
import '../models/presence.dart';
import '../models/seance.dart';
import '../models/user_profile.dart';
import '../services/supabase_service.dart';

class AttendanceProvider extends ChangeNotifier {
  final SupabaseService _service;
  List<Presence> _seancePresences = [];
  List<Presence> _studentPresences = [];
  bool _isLoading = false;

  AttendanceProvider({SupabaseService? service}) : _service = service ?? SupabaseService();

  List<Presence> get seancePresences => _seancePresences;
  List<Presence> get studentPresences => _studentPresences;
  bool get isLoading => _isLoading;

  // Statistiques calculées pour l'étudiant
  int get totalSessions => _studentPresences.length;
  int get totalPresent => _studentPresences.where((p) => p.isPresent).length;
  int get totalAbsent => _studentPresences.where((p) => p.isAbsent).length;
  int get totalLate => _studentPresences.where((p) => p.isLate).length;
  int get totalExcused => _studentPresences.where((p) => p.isExcused).length;

  double get attendanceRate {
    if (totalSessions == 0) return 100.0;
    return ((totalPresent + totalExcused) / totalSessions) * 100.0;
  }

  bool isAtRisk(int maxAbsences) {
    return totalAbsent >= maxAbsences;
  }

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
      _studentPresences = await _service.getPresencesForStudent(studentId);
    } catch (e) {
      debugPrint('Error loading student presences: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Auto-déclaration par l'étudiant
  Future<bool> autoDeclarePresence(Seance seance, UserProfile student, {String? pinEntered}) async {
    if (!seance.autoDeclarationOuverte) {
      return false;
    }

    if (seance.codePin != null && seance.codePin!.isNotEmpty) {
      if (pinEntered != seance.codePin) {
        return false;
      }
    }

    final newPresence = Presence(
      id: 'p_${DateTime.now().millisecondsSinceEpoch}',
      seanceId: seance.id,
      etudiantId: student.id,
      etudiantName: student.fullName,
      status: 'present',
      declarationType: 'auto_declare',
      declaredAt: DateTime.now(),
    );

    await _service.savePresence(newPresence);
    await loadPresencesForStudent(student.id);
    return true;
  }

  // Enseignant : Pointer un étudiant (Présent, Absent, Retard, Justifié)
  Future<void> markStudent({
    required String seanceId,
    required String studentId,
    required String studentName,
    required String status,
    required String validatorId,
  }) async {
    final presence = Presence(
      id: 'p_${seanceId.substring(0, 8)}_${studentId.substring(0, 8)}',
      seanceId: seanceId,
      etudiantId: studentId,
      etudiantName: studentName,
      status: status,
      declarationType: 'enseignant',
      declaredAt: DateTime.now(),
      validatedAt: DateTime.now(),
      validatedBy: validatorId,
    );

    await _service.savePresence(presence);
    await loadPresencesForSeance(seanceId);
  }
}
