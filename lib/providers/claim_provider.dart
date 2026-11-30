import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../models/reclamation.dart';
import '../services/supabase_service.dart';

class ClaimProvider extends ChangeNotifier {
  final SupabaseService _service;
  List<Reclamation> _reclamations = [];
  bool _isLoading = false;
  String? _studentFilter;
  static const _uuid = Uuid();

  ClaimProvider({SupabaseService? service})
      : _service = service ?? SupabaseService();

  List<Reclamation> get reclamations => _reclamations;
  bool get isLoading => _isLoading;
  List<Reclamation> get pendingClaims =>
      _reclamations.where((r) => r.isPending).toList();
  List<Reclamation> get awaitingDirector =>
      _reclamations.where((r) => r.isAwaitingDirector).toList();
  List<Reclamation> get resolvedClaims =>
      _reclamations.where((r) => r.isResolved).toList();

  Future<void> loadReclamations({String? studentId}) async {
    _studentFilter = studentId;
    _isLoading = true;
    notifyListeners();
    try {
      _reclamations =
          await _service.getReclamations(studentId: studentId);
    } catch (e) {
      debugPrint('Error loading reclamations: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> submitClaim({
    required String presenceId,
    required String studentId,
    required String studentName,
    required String matiereLabel,
    required DateTime dateSeance,
    required String motif,
    String? pieceJointeUrl,
  }) async {
    final claim = Reclamation(
      id: _uuid.v4(),
      presenceId: presenceId,
      etudiantId: studentId,
      etudiantName: studentName,
      matiereLabel: matiereLabel,
      dateSeance: dateSeance,
      motif: motif,
      pieceJointeUrl: pieceJointeUrl,
      status: 'en_attente',
      createdAt: DateTime.now(),
    );

    await _service.submitReclamation(claim);
    await loadReclamations(studentId: _studentFilter);
  }

  /// Preliminary opinion from the teacher who owns the course.
  Future<void> setTeacherOpinion(String claimId, String avis) async {
    final idx = _reclamations.indexWhere((r) => r.id == claimId);
    if (idx == -1) return;
    final updated = _reclamations[idx].copyWith(
      status: 'avis_enseignant',
      avisEnseignant: avis,
    );
    await _service.updateReclamation(updated);
    await loadReclamations(studentId: _studentFilter);
  }

  /// Final and binding arbitration by the director.
  ///
  /// An accepted claim also converts the linked attendance record to
  /// "excused", so the student's statistics update immediately.
  Future<void> arbitrateClaim({
    required String claimId,
    required bool isAccepted,
    required String decision,
    String? directorId,
  }) async {
    final idx = _reclamations.indexWhere((r) => r.id == claimId);
    if (idx == -1) return;
    final claim = _reclamations[idx];
    final updated = claim.copyWith(
      status: isAccepted ? 'validee' : 'rejetee',
      decisionDirecteur: decision,
      resolvedAt: DateTime.now(),
    );
    await _service.updateReclamation(updated);

    if (isAccepted) {
      await _service.updatePresenceStatus(
        claim.presenceId,
        'justifie',
        validatorId: directorId,
      );
    }

    await loadReclamations(studentId: _studentFilter);
  }
}
