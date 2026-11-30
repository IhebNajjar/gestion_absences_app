import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../models/user_profile.dart';
import '../services/supabase_service.dart';

class AuthProvider extends ChangeNotifier {
  final SupabaseService _service;
  UserProfile? _currentUser;
  bool _isLoading = false;
  String? _error;

  AuthProvider({SupabaseService? service})
      : _service = service ?? SupabaseService();

  UserProfile? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _currentUser != null;
  String? get error => _error;

  Future<void> signInWithEmail(String email) async {
    if (email.trim().isEmpty) {
      _error = 'Please enter your institutional email address.';
      notifyListeners();
      return;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final profile = await _service.getProfile(email.trim());
      if (profile != null) {
        _currentUser = profile;
      } else {
        _currentUser = _fallbackProfile(email.trim());
      }
    } catch (e) {
      debugPrint('Sign in error: $e');
      _error = 'Unable to sign in right now. Please try a demo account.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// One-click demo access used for the presentation and evaluation.
  void signInAsRole(String role) {
    _error = null;
    switch (role) {
      case 'enseignant':
        _currentUser = DemoData.teacher;
        break;
      case 'directeur':
        _currentUser = DemoData.director;
        break;
      default:
        _currentUser = DemoData.student;
    }
    notifyListeners();
  }

  void signInAsDemo(UserProfile profile) {
    _currentUser = profile;
    _error = null;
    notifyListeners();
  }

  void signOut() {
    _currentUser = null;
    _error = null;
    notifyListeners();
  }

  UserProfile _fallbackProfile(String email) {
    final lower = email.toLowerCase();
    if (lower.contains('director') || lower.contains('directeur')) {
      return UserProfile(
        id: DemoIds.director,
        email: email,
        fullName: 'Dr. Moncef Ben Salem',
        role: 'directeur',
      );
    }
    if (lower.contains('prof') || lower.contains('teacher')) {
      return UserProfile(
        id: DemoIds.teacher,
        email: email,
        fullName: 'Pr. Yassine Trabelsi',
        role: 'enseignant',
      );
    }
    return UserProfile(
      id: DemoIds.iheb,
      email: email,
      fullName: email.split('@').first.replaceAll('.', ' ').toUpperCase(),
      role: 'etudiant',
      classId: DemoIds.classId,
    );
  }
}
