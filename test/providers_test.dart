import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_absences_app/data/demo_data.dart';
import 'package:gestion_absences_app/providers/audit_provider.dart';
import 'package:gestion_absences_app/providers/claim_provider.dart';
import 'package:gestion_absences_app/services/supabase_service.dart';

void main() {
  group('Claim workflow and audit trail', () {
    late SupabaseService service;

    setUp(() {
      SupabaseService.resetDemoData();
      service = SupabaseService();
    });

    test('a teacher recommendation moves a claim to teacher review', () async {
      final claims = ClaimProvider(service: service);
      await claims.loadReclamations();

      final pending = claims.reclamations.firstWhere((c) => c.isPending);
      await claims.setTeacherOpinion(
        pending.id,
        'Favourable: the medical certificate matches the session.',
      );

      final updated =
          claims.reclamations.firstWhere((c) => c.id == pending.id);
      expect(updated.hasTeacherOpinion, true);
      expect(updated.avisEnseignant, contains('Favourable'));
      expect(updated.isAwaitingDirector, true);
    });

    test('approving a claim converts the linked absence to excused', () async {
      final claims = ClaimProvider(service: service);
      await claims.loadReclamations();

      final claim = claims.reclamations.firstWhere((c) => c.isPending);
      await claims.arbitrateClaim(
        claimId: claim.id,
        isAccepted: true,
        decision: 'Approved by the directorate.',
        directorId: DemoIds.director,
      );

      final decided = claims.reclamations.firstWhere((c) => c.id == claim.id);
      expect(decided.isAccepted, true);
      expect(decided.decisionDirecteur, 'Approved by the directorate.');
      expect(decided.resolvedAt, isNotNull);

      final presences =
          await service.getPresencesForStudent(claim.etudiantId);
      final linked = presences.firstWhere((p) => p.id == claim.presenceId);
      expect(linked.status, 'justifie');
    });

    test('rejecting a claim leaves the absence unjustified', () async {
      final claims = ClaimProvider(service: service);
      await claims.loadReclamations();

      final claim = claims.reclamations.firstWhere((c) => c.isPending);
      await claims.arbitrateClaim(
        claimId: claim.id,
        isAccepted: false,
        decision: 'Rejected: no evidence provided.',
        directorId: DemoIds.director,
      );

      final decided = claims.reclamations.firstWhere((c) => c.id == claim.id);
      expect(decided.isRejected, true);

      final presences =
          await service.getPresencesForStudent(claim.etudiantId);
      final linked = presences.firstWhere((p) => p.id == claim.presenceId);
      expect(linked.status, isNot('justifie'));
    });

    test('audit logging records and filters traceable events', () {
      final audit = AuditProvider(service: service);
      audit.log(
        actor: DemoData.director,
        action: 'DIRECTOR_DECISION',
        description: 'Approved a claim and excused the absence.',
        category: 'claims',
        targetTable: 'reclamations',
        targetId: 'r1',
      );
      audit.log(
        actor: DemoData.teacher,
        action: 'ROLL_CALL_VALIDATED',
        description: 'Validated the roll call for Web Development.',
        category: 'attendance',
        targetTable: 'seances',
        targetId: 's1',
      );

      expect(audit.logs.length, 2);
      expect(audit.byCategory('claims').length, 1);
      expect(audit.byCategory('attendance').length, 1);
      expect(audit.byCategory('all').length, 2);
      expect(
        audit.logs.first.actionLabel,
        'Roll call validated',
        reason: 'newest entry is listed first',
      );
    });
  });
}
