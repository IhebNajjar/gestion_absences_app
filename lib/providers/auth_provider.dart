import 'package:flutter/material.dart';
import '../models/user_profile.dart';
import '../services/supabase_service.dart';

class AuthProvider extends ChangeNotifier {
  final SupabaseService _service;
  UserProfile? _currentUser;
  bool _isLoading = false;

  AuthProvider({SupabaseService? service}) : _service = service ?? SupabaseService() {
    // Par défaut, connecter l'étudiant pour démarrer rapidement
    signInAsRole('etudiant');
  }

  UserProfile? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _currentUser != null;

  Future<void> signInWithEmail(String email) async {
    _isLoading = true;
    notifyListeners();

    try {
      final profile = await _service.getProfile(email);
      _currentUser = profile;
    } catch (e) {
      debugPrint('Sign in error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Permet de basculer en un clic entre les 3 rôles pour les démos & soutenances
  void signInAsRole(String role) {
    if (role == 'etudiant') {
      _currentUser = UserProfile(
        id: '77777777-7777-7777-7777-777777777771',
        email: 'iheb.najjar@dsi31.tn',
        fullName: 'Iheb Najjar',
        role: 'etudiant',
        classId: '11111111-1111-1111-1111-111111111111',
      );
    } else if (role == 'enseignant') {
      _currentUser = UserProfile(
        id: '88888888-8888-8888-8888-888888888888',
        email: 'prof@dsi31.tn',
        fullName: 'Pr. Yassine Trabelsi',
        role: 'enseignant',
      );
    } else if (role == 'directeur') {
      _currentUser = UserProfile(
        id: '99999999-9999-9999-9999-999999999999',
        email: 'directeur@dsi31.tn',
        fullName: 'Dr. Moncef Ben Salem',
        role: 'directeur',
      );
    }
    notifyListeners();
  }

  void signOut() {
    _currentUser = null;
    notifyListeners();
  }
}
