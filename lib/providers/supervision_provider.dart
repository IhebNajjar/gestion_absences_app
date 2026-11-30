import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../models/matiere.dart';
import '../models/presence.dart';
import '../models/seance.dart';
import '../models/user_profile.dart';
import '../services/supabase_service.dart';

class CourseStat {
  final Matiere matiere;
  final int recorded;
  final int attended;
  final int absent;

  CourseStat({
    required this.matiere,
    required this.recorded,
    required this.attended,
    required this.absent,
  });

  double get rate => recorded == 0 ? 100 : (attended / recorded) * 100;
}

class StudentRisk {
  final UserProfile student;
  final int totalAbsences;
  final int sessions;
  final int attended;
  final List<String> flaggedCourses;

  StudentRisk({
    required this.student,
    required this.totalAbsences,
    required this.sessions,
    required this.attended,
    required this.flaggedCourses,
  });

  double get rate => sessions == 0 ? 100 : (attended / sessions) * 100;
}

class StudentSummary {
  final UserProfile student;
  final int totalRecorded;
  final int attended;
  final int late;
  final int excused;
  final int absent;
  final List<String> flaggedCourses;

  StudentSummary({
    required this.student,
    required this.totalRecorded,
    required this.attended,
    required this.late,
    required this.excused,
    required this.absent,
    required this.flaggedCourses,
  });

  double get rate => totalRecorded == 0 ? 100 : (attended / totalRecorded) * 100;
  bool get isAtRisk => absent >= 3 || flaggedCourses.isNotEmpty;
  bool get hasWarning => absent > 0 && !isAtRisk;
  bool get isGoodStanding => absent == 0;
}

/// Aggregates institution-wide data for the director's supervision dashboard.
class SupervisionProvider extends ChangeNotifier {
  final SupabaseService _service;
  List<UserProfile> _profiles = [];
  List<Presence> _presences = [];
  List<Seance> _seances = [];
  List<Matiere> _matieres = [];
  bool _isLoading = false;

  SupervisionProvider({SupabaseService? service})
      : _service = service ?? SupabaseService();

  bool get isLoading => _isLoading;
  List<UserProfile> get profiles => _profiles;
  List<Presence> get presences => _presences;
  List<Seance> get seances => _seances;
  List<Matiere> get matieres => _matieres;

  List<UserProfile> get students =>
      _profiles.where((p) => p.isStudent).toList();

  Future<void> loadAll() async {
    _isLoading = true;
    notifyListeners();
    try {
      _profiles = await _service.getProfiles(classId: DemoIds.classId);
      _presences = await _service.getAllPresences();
      _seances = await _service.getAllSeances();
      _matieres = await _service.getMatieres();
    } catch (e) {
      debugPrint('Error loading supervision data: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  int get totalStudents => students.length;
  int get totalSessions => _seances.length;
  int get totalRecords => _presences.length;
  int get presentCount => _presences.where((p) => p.isPresent).length;
  int get lateCount => _presences.where((p) => p.isLate).length;
  int get excusedCount => _presences.where((p) => p.isExcused).length;
  int get absentCount => _presences.where((p) => p.isAbsent).length;
  int get attendedCount => _presences.where((p) => p.isAttended).length;

  double get attendanceRate =>
      totalRecords == 0 ? 100 : (attendedCount / totalRecords) * 100;

  int get sessionsThisWeek {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final end = start.add(const Duration(days: 7));
    return _seances.where((s) {
      return !s.dateSeance.isBefore(start) && s.dateSeance.isBefore(end);
    }).length;
  }

  String? _subjectCodeFor(Presence presence) {
    if (presence.matiereCode != null) return presence.matiereCode;
    for (final seance in _seances) {
      if (seance.id == presence.seanceId) return seance.matiereCode;
    }
    return null;
  }

  List<CourseStat> get courseStats {
    return _matieres.map((matiere) {
      final records = _presences.where(
        (p) => _subjectCodeFor(p) == matiere.code,
      );
      final attended = records.where((p) => p.isAttended).length;
      final absent = records.where((p) => p.isAbsent).length;
      return CourseStat(
        matiere: matiere,
        recorded: records.length,
        attended: attended,
        absent: absent,
      );
    }).toList();
  }

  List<StudentRisk> get atRiskStudents {
    final risks = <StudentRisk>[];
    for (final student in students) {
      final records =
          _presences.where((p) => p.etudiantId == student.id).toList();
      if (records.isEmpty) continue;
      final absences = records.where((p) => p.isAbsent).length;
      final attended = records.where((p) => p.isAttended).length;
      final absencesByCourse = <String, int>{};
      for (final presence in records.where((p) => p.isAbsent)) {
        final code = _subjectCodeFor(presence) ?? 'UNKNOWN';
        absencesByCourse[code] = (absencesByCourse[code] ?? 0) + 1;
      }
      final flagged = <String>[];
      for (final entry in absencesByCourse.entries) {
        final matiere = _matieres.where((m) => m.code == entry.key);
        final threshold =
            matiere.isEmpty ? 3 : matiere.first.maxAbsencesAllowed;
        if (entry.value >= threshold) {
          flagged.add('${entry.key} ${entry.value}/$threshold');
        }
      }
      // Institutional elimination threshold: 3 unjustified absences.
      if (absences >= 3 || flagged.isNotEmpty) {
        risks.add(StudentRisk(
          student: student,
          totalAbsences: absences,
          sessions: records.length,
          attended: attended,
          flaggedCourses: flagged,
        ));
      }
    }
    risks.sort((a, b) => b.totalAbsences.compareTo(a.totalAbsences));
    return risks;
  }

  List<StudentSummary> get studentSummaries {
    final list = <StudentSummary>[];
    for (final student in students) {
      final records =
          _presences.where((p) => p.etudiantId == student.id).toList();
      final total = records.length;
      final attended = records.where((p) => p.isAttended).length;
      final late = records.where((p) => p.isLate).length;
      final excused = records.where((p) => p.isExcused).length;
      final absent = records.where((p) => p.isAbsent).length;

      final absencesByCourse = <String, int>{};
      for (final presence in records.where((p) => p.isAbsent)) {
        final code = _subjectCodeFor(presence) ?? 'UNKNOWN';
        absencesByCourse[code] = (absencesByCourse[code] ?? 0) + 1;
      }
      final flagged = <String>[];
      for (final entry in absencesByCourse.entries) {
        final matiere = _matieres.where((m) => m.code == entry.key);
        final threshold =
            matiere.isEmpty ? 3 : matiere.first.maxAbsencesAllowed;
        if (entry.value >= threshold) {
          flagged.add('${entry.key} ${entry.value}/$threshold');
        }
      }

      list.add(StudentSummary(
        student: student,
        totalRecorded: total,
        attended: attended,
        late: late,
        excused: excused,
        absent: absent,
        flaggedCourses: flagged,
      ));
    }
    return list;
  }

  int get atRiskCount => atRiskStudents.length;

  List<Presence> get recentActivity {
    final list = List.of(_presences)
      ..sort((a, b) => b.declaredAt.compareTo(a.declaredAt));
    return list.take(8).toList();
  }
}
