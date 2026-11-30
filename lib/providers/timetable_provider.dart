import 'package:flutter/material.dart';

import '../models/seance.dart';
import '../models/user_profile.dart';
import '../services/supabase_service.dart';

class TimetableProvider extends ChangeNotifier {
  final SupabaseService _service;
  DateTime _selectedDate = DateTime.now();
  List<Seance> _seances = [];
  bool _isLoading = false;

  TimetableProvider({SupabaseService? service})
      : _service = service ?? SupabaseService();

  DateTime get selectedDate => _selectedDate;
  List<Seance> get seances => _seances;
  bool get isLoading => _isLoading;

  void setDate(DateTime date, {UserProfile? user}) {
    _selectedDate = date;
    loadSeances(user: user);
  }

  void shiftWeek(int days, {UserProfile? user}) {
    setDate(_selectedDate.add(Duration(days: days)), user: user);
  }

  Future<void> loadSeances({UserProfile? user}) async {
    _isLoading = true;
    notifyListeners();

    try {
      String? classId;
      String? enseignantId;

      if (user != null) {
        if (user.isStudent) {
          classId = user.classId;
        } else if (user.isTeacher) {
          enseignantId = user.id;
        }
      }

      _seances = await _service.getSeances(
        date: _selectedDate,
        classId: classId,
        enseignantId: enseignantId,
      );
    } catch (e) {
      debugPrint('Error loading seances: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> toggleAutoDeclaration(
    String seanceId,
    bool open, {
    String? pin,
    UserProfile? user,
  }) async {
    await _service.updateSeanceStatus(
      seanceId,
      autoDeclaration: open,
      codePin: open ? pin : null,
      clearPin: !open,
      status: open ? 'en_cours' : null,
    );
    await loadSeances(user: user);
  }

  Future<void> setSeanceStatus(
    String seanceId,
    String status, {
    UserProfile? user,
  }) async {
    await _service.updateSeanceStatus(seanceId, status: status);
    await loadSeances(user: user);
  }

  Seance? findById(String id) {
    for (final seance in _seances) {
      if (seance.id == id) return seance;
    }
    return null;
  }
}
