// ==============================================================================
// EduPresence DSI 31 — Custom Claims & Absence Testing Playground
//
// File: test/custom_claims_test.dart
//
// This file is designed for you to test and experiment with claims (réclamations)
// across students, teachers, and directors.
//
// How to run this test file:
//   flutter test test/custom_claims_test.dart
//
// How to run all tests:
//   flutter test
// ==============================================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_absences_app/data/demo_data.dart';
import 'package:gestion_absences_app/models/reclamation.dart';
import 'package:gestion_absences_app/providers/claim_provider.dart';
import 'package:gestion_absences_app/providers/supervision_provider.dart';
import 'package:gestion_absences_app/services/supabase_service.dart';

void main() {
  late SupabaseService service;
  late ClaimProvider claimProvider;

  setUp(() async {
    // Resets demo data before each test to guarantee test isolation
    SupabaseService.resetDemoData();
    service = SupabaseService();
    claimProvider = ClaimProvider(service: service);
    await claimProvider.loadReclamations();
  });

  // ============================================================================
  // SECTION 1: WORKING REFERENCE TESTS (Run automatically and pass out of the box)
  // ============================================================================

  group('Reference Claims Tests — Student Workflow', () {
    test('Student can submit a new claim with medical justification', () async {
      final initialCount = claimProvider.reclamations.length;

      await claimProvider.submitClaim(
        presenceId: 'test-presence-001',
        studentId: DemoIds.iheb,
        studentName: 'Iheb Najjar',
        matiereLabel: 'Cross-Platform Development (Flutter)',
        dateSeance: DateTime.now(),
        motif: '[Medical certificate] Severe fever and flu symptoms.',
        pieceJointeUrl: 'https://storage.supabase.co/evidence/doctor_note.pdf',
      );

      expect(claimProvider.reclamations.length, initialCount + 1);

      final newClaim = claimProvider.reclamations.first;
      expect(newClaim.etudiantId, DemoIds.iheb);
      expect(newClaim.isPending, isTrue);
      expect(newClaim.pieceJointeUrl, isNotNull);
      expect(newClaim.motif, contains('Medical certificate'));
    });

    test('Student can query their specific list of claims', () async {
      await claimProvider.loadReclamations(studentId: DemoIds.iheb);

      expect(claimProvider.reclamations.isNotEmpty, isTrue);
      for (final claim in claimProvider.reclamations) {
        expect(claim.etudiantId, DemoIds.iheb);
      }
    });
  });

  group('Reference Claims Tests — Teacher Workflow', () {
    test('Teacher can formulate a favorable opinion on a pending claim', () async {
      final pendingClaim = claimProvider.reclamations.firstWhere(
        (c) => c.isPending,
      );

      await claimProvider.setTeacherOpinion(
        pendingClaim.id,
        'Favourable: Valid medical prescription provided.',
      );

      final updated = claimProvider.reclamations.firstWhere(
        (c) => c.id == pendingClaim.id,
      );

      expect(updated.status, 'avis_enseignant');
      expect(updated.hasTeacherOpinion, isTrue);
      expect(updated.avisEnseignant, contains('Favourable'));
      expect(updated.isAwaitingDirector, isTrue);
    });

    test('Teacher can formulate an unfavorable opinion on an unjustified claim', () async {
      final pendingClaim = claimProvider.reclamations.firstWhere(
        (c) => c.isPending,
      );

      await claimProvider.setTeacherOpinion(
        pendingClaim.id,
        'Unfavourable: No legitimate reason or proof provided.',
      );

      final updated = claimProvider.reclamations.firstWhere(
        (c) => c.id == pendingClaim.id,
      );

      expect(updated.status, 'avis_enseignant');
      expect(updated.avisEnseignant, contains('Unfavourable'));
    });
  });

  group('Reference Claims Tests — Director Workflow', () {
    test('Director can validate a claim and automatically excuse the linked absence', () async {
      // Find a claim that has a teacher opinion or is pending
      final claimToArbitrate = claimProvider.reclamations.firstWhere(
        (c) => c.status == 'avis_enseignant' || c.isPending,
      );

      await claimProvider.arbitrateClaim(
        claimId: claimToArbitrate.id,
        isAccepted: true,
        decision: 'Approved: Absence is officially excused by the Director.',
        directorId: DemoIds.director,
      );

      final arbitrated = claimProvider.reclamations.firstWhere(
        (c) => c.id == claimToArbitrate.id,
      );

      expect(arbitrated.isAccepted, isTrue);
      expect(arbitrated.status, 'validee');
      expect(arbitrated.decisionDirecteur, contains('officially excused'));
      expect(arbitrated.resolvedAt, isNotNull);

      // Check linked presence is now 'justifie' (excused)
      final presences = await service.getPresencesForStudent(claimToArbitrate.etudiantId);
      final linkedPresence = presences.firstWhere((p) => p.id == claimToArbitrate.presenceId);
      expect(linkedPresence.status, 'justifie');
    });

    test('Director can reject a contested absence', () async {
      final claimToArbitrate = claimProvider.reclamations.firstWhere(
        (c) => c.status == 'avis_enseignant' || c.isPending,
      );

      await claimProvider.arbitrateClaim(
        claimId: claimToArbitrate.id,
        isAccepted: false,
        decision: 'Rejected: Document was submitted past the 48-hour deadline.',
        directorId: DemoIds.director,
      );

      final arbitrated = claimProvider.reclamations.firstWhere(
        (c) => c.id == claimToArbitrate.id,
      );

      expect(arbitrated.isRejected, isTrue);
      expect(arbitrated.status, 'rejetee');
      expect(arbitrated.decisionDirecteur, contains('48-hour deadline'));
    });
  });

  // ============================================================================
  // SECTION 2: TEMPLATE SKELETONS FOR YOU TO WRITE MORE TESTS
  //
  // Use these empty templates to create your own test scenarios!
  // Simply fill in the logic or uncomment the code inside.
  // ============================================================================

  group('Your Custom Claims Tests (Fill in & Expand Here)', () {
    test('Template 1: Test creating a custom claim with your own data', () async {
      // TODO: 1. Define your custom test claim
      final myCustomClaim = Reclamation(
        id: 'my-custom-claim-001',
        presenceId: 'presence-xyz',
        etudiantId: DemoIds.iheb,
        etudiantName: 'Iheb Najjar',
        matiereLabel: 'Cloud Computing & DevOps',
        dateSeance: DateTime.now(),
        motif: '[Transport delay] SNTRI bus breakdown on route to campus.',
        pieceJointeUrl: 'https://example.com/bus-ticket.jpg',
        status: 'en_attente',
        createdAt: DateTime.now(),
      );

      // TODO: 2. Save it through the service or provider
      await service.submitReclamation(myCustomClaim);
      await claimProvider.loadReclamations();

      // TODO: 3. Verify it is present in the list
      final found = claimProvider.reclamations.any((c) => c.id == 'my-custom-claim-001');
      expect(found, isTrue);

      // TODO: 4. Add your own assertions below:
      // expect(myCustomClaim.motif, contains('SNTRI'));
    });

    test('Template 2: Test teacher reviewing multiple claims', () async {
      // TODO: Write your test here
      // Example:
      // 1. Get all pending claims: final pending = claimProvider.reclamations.where((c) => c.isPending).toList();
      // 2. Iterate and give opinions
      // 3. Verify that none are left as 'en_attente'
      expect(true, isTrue); // Replace with your assertions!
    });

    test('Template 3: Test filtering claims by status or subject', () async {
      // TODO: Write your test here
      // Example:
      // final validated = claimProvider.reclamations.where((c) => c.status == 'validee').toList();
      // expect(validated.isNotEmpty, isTrue);
      expect(true, isTrue); // Replace with your assertions!
    });

    test('Template 4: Test director final arbitration statistics', () async {
      // TODO: Write your test here
      // Example:
      // final totalPendingArbitration = claimProvider.reclamations
      //     .where((r) => r.status == 'avis_enseignant' || r.isPending)
      //     .length;
      // expect(totalPendingArbitration, greaterThanOrEqualTo(0));
      expect(true, isTrue); // Replace with your assertions!
    });

    test('Template 5: Empty test scaffold for any scenario you want', () async {
      // TODO: Your custom scenario here
      // Step A: Setup data
      // Step B: Call provider method
      // Step C: Verify expected outcome
      expect(1 + 1, equals(2));
    });
  });

  group('Claims & Students Search, Filter and Sorting Tests', () {
    test('Claims can be searched by student name, course or reason keyword', () async {
      await claimProvider.loadReclamations();
      final allClaims = claimProvider.reclamations;
      expect(allClaims.isNotEmpty, isTrue);

      // Search by student name
      final ihebClaims = allClaims.where(
        (c) => (c.etudiantName ?? '').toLowerCase().contains('iheb'),
      ).toList();
      expect(ihebClaims.isNotEmpty, isTrue);

      // Search by course
      final flutterClaims = allClaims.where(
        (c) => (c.matiereLabel ?? '').toLowerCase().contains('flutter'),
      ).toList();
      expect(flutterClaims.isNotEmpty, isTrue);

      // Search by reason keyword
      final medicalClaims = allClaims.where(
        (c) => c.motif.toLowerCase().contains('medical'),
      ).toList();
      expect(medicalClaims.isNotEmpty, isTrue);
    });

    test('Claims can be filtered by workflow status and evidence attachment', () async {
      await claimProvider.loadReclamations();
      final all = claimProvider.reclamations;

      final pending = all.where((c) => c.status == 'en_attente').toList();
      final reviewed = all.where((c) => c.status == 'avis_enseignant').toList();
      final approved = all.where((c) => c.status == 'validee').toList();
      final rejected = all.where((c) => c.status == 'rejetee').toList();

      expect(pending.isNotEmpty, isTrue);
      expect(reviewed.isNotEmpty, isTrue);
      expect(approved.isNotEmpty, isTrue);
      expect(rejected.isNotEmpty, isTrue);

      final withAttachments = all.where((c) => c.pieceJointeUrl != null).toList();
      expect(withAttachments.isNotEmpty, isTrue);
    });

    test('Claims can be sorted by creation date and student name', () async {
      await claimProvider.loadReclamations();
      final list = List.of(claimProvider.reclamations);

      // Sort by newest
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      expect(list.first.createdAt.isAfter(list.last.createdAt) ||
          list.first.createdAt.isAtSameMomentAs(list.last.createdAt), isTrue);

      // Sort by student name A-Z
      list.sort((a, b) => (a.etudiantName ?? '').compareTo(b.etudiantName ?? ''));
      expect((list.first.etudiantName ?? '').compareTo(list.last.etudiantName ?? '') <= 0, isTrue);
    });

    test('SupervisionProvider calculates student summaries and allows searching/sorting students', () async {
      final supervision = SupervisionProvider(service: service);
      await supervision.loadAll();

      final summaries = supervision.studentSummaries;
      expect(summaries.isNotEmpty, isTrue);

      // Search student by name
      final matches = summaries.where(
        (s) => s.student.fullName.toLowerCase().contains('sarah'),
      ).toList();
      expect(matches.length, 1);
      expect(matches.first.student.fullName, contains('Sarah Khalil'));

      // Filter by risk level
      final atRisk = summaries.where((s) => s.isAtRisk).toList();
      expect(atRisk.isNotEmpty, isTrue);

      // Sort by lowest attendance rate
      final sortedByRate = List.of(summaries)..sort((a, b) => a.rate.compareTo(b.rate));
      expect(sortedByRate.first.rate, lessThanOrEqualTo(sortedByRate.last.rate));
    });
  });
}
