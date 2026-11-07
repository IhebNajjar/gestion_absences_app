import 'package:flutter/material.dart';
import '../models/reclamation.dart';
import '../services/supabase_service.dart';

class ClaimProvider extends ChangeNotifier {
  final SupabaseService _service;
  List<Reclamation> _reclamations = [];
  bool _isLoading = false;

  ClaimProvider({SupabaseService? service}) : _service = service ?? SupabaseService();

  List<Reclamation> get reclamations => _reclamations;
  bool get isLoading => _isLoading;

  Future<void> loadReclamations({String? studentId}) async {
    _isLoading = true;
    notifyListeners();

    try {
      _reclamations = await _service.getReclamations(studentId: studentId);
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
      id: 'rec_${DateTime.now().millisecondsSinceEpoch}',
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
    await loadReclamations(studentId: studentId);
  }

  // Avis préliminaire de l'enseignant
  Future<void> setTeacherOpinion(String claimId, String avis) async {
    final idx = _reclamations.indexWhere((r) => r.id == claimId);
    if (idx != -1) {
      final r = _reclamations[idx];
      final updated = Reclamation(
        id: r.id,
        presenceId: r.presenceId,
        etudiantId: r.etudiantId,
        etudiantName: r.etudiantName,
        matiereLabel: r.matiereLabel,
        dateSeance: r.dateSeance,
        motif: r.motif,
        pieceJointeUrl: r.pieceJointeUrl,
        status: 'avis_enseignant',
        avisEnseignant: avis,
        decisionDirecteur: r.decisionDirecteur,
        createdAt: r.createdAt,
      );
      await _service.updateReclamation(updated);
      await loadReclamations();
    }
  }

  // Décision finale du Directeur
  Future<void> arbitrateClaim({
    required String claimId,
    required bool isAccepted,
    required String decision,
  }) async {
    final idx = _reclamations.indexWhere((r) => r.id == claimId);
    if (idx != -1) {
      final r = _reclamations[idx];
      final updated = Reclamation(
        id: r.id,
        presenceId: r.presenceId,
        etudiantId: r.etudiantId,
        etudiantName: r.etudiantName,
        matiereLabel: r.matiereLabel,
        dateSeance: r.dateSeance,
        motif: r.motif,
        pieceJointeUrl: r.pieceJointeUrl,
        status: isAccepted ? 'validee' : 'rejetee',
        avisEnseignant: r.avisEnseignant,
        decisionDirecteur: decision,
        createdAt: r.createdAt,
        resolvedAt: DateTime.now(),
      );
      await _service.updateReclamation(updated);
      await loadReclamations();
    }
  }
}
