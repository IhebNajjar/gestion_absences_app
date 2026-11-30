import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_absences_app/models/audit_log.dart';
import 'package:gestion_absences_app/models/user_profile.dart';
import 'package:gestion_absences_app/models/seance.dart';
import 'package:gestion_absences_app/models/presence.dart';
import 'package:gestion_absences_app/models/reclamation.dart';

void main() {
  group('Models Unit Tests', () {
    test('UserProfile role getters should work correctly', () {
      final student = UserProfile(
        id: '1',
        email: 'iheb@dsi31.edu',
        fullName: 'Iheb Najjar',
        role: 'etudiant',
      );
      expect(student.isStudent, true);
      expect(student.isTeacher, false);
      expect(student.isDirector, false);

      final teacher = UserProfile(
        id: '2',
        email: 'yassine@dsi31.edu',
        fullName: 'Pr. Yassine',
        role: 'enseignant',
      );
      expect(teacher.isTeacher, true);
      expect(teacher.isStudent, false);

      final director = UserProfile(
        id: '3',
        email: 'director@dsi31.edu',
        fullName: 'Dr. Moncef',
        role: 'directeur',
      );
      expect(director.isDirector, true);
      expect(director.isTeacher, false);

      expect(teacher.firstName, 'Yassine');
      expect(director.firstName, 'Moncef');
      expect(student.firstName, 'Iheb');
    });

    test('Seance fromMap should deserialize correctly', () {
      final map = {
        'id': 's1',
        'matiere_id': 'm1',
        'matiere_label': 'Cross-Platform Development',
        'matiere_code': 'MOB-CROSS',
        'enseignant_id': 'e1',
        'enseignant_name': 'Pr. Yassine',
        'class_id': 'c1',
        'class_code': 'DSI31',
        'date_seance': '2026-11-10',
        'heure_debut': '08:30:00',
        'heure_fin': '10:00:00',
        'salle': 'CS Lab 3',
        'status': 'en_cours',
        'auto_declaration_ouverte': true,
        'code_pin': '1234',
      };

      final seance = Seance.fromMap(map);
      expect(seance.id, 's1');
      expect(seance.matiereCode, 'MOB-CROSS');
      expect(seance.salle, 'CS Lab 3');
      expect(seance.isOngoing, true);
      expect(seance.autoDeclarationOuverte, true);
      expect(seance.codePin, '1234');
      expect(seance.heureDebut, '08:30');
      expect(seance.heureFin, '10:00');
    });

    test('Presence status helpers report attendance correctly', () {
      Presence build(String status, {DateTime? validatedAt}) => Presence(
            id: 'p1',
            seanceId: 's1',
            etudiantId: 'e1',
            status: status,
            declaredAt: DateTime.now(),
            validatedAt: validatedAt,
          );

      expect(build('present').isPresent, true);
      expect(build('present').isAttended, true);
      expect(build('retard').isLate, true);
      expect(build('retard').isAttended, true);
      expect(build('justifie').isExcused, true);
      expect(build('absent').isAbsent, true);
      expect(build('absent').isAttended, false);
      expect(build('absent').statusLabel, 'Absent');
    });

    test('A self-declaration is pending until a teacher validates it', () {
      final pending = Presence(
        id: 'p2',
        seanceId: 's1',
        etudiantId: 'e1',
        status: 'present',
        declarationType: 'auto_declare',
        declaredAt: DateTime.now(),
      );
      expect(pending.isSelfDeclared, true);
      expect(pending.isPendingValidation, true);
      expect(pending.declarationLabel, 'Self-declared');

      final validated = pending.copyWith(validatedAt: DateTime.now());
      expect(validated.isPendingValidation, false);

      final cleared = validated.copyWith(clearValidation: true);
      expect(cleared.validatedAt, null);
      expect(cleared.isPendingValidation, true);
    });

    test('Reclamation lifecycle statuses evaluate correctly', () {
      Reclamation build(String status) => Reclamation(
            id: 'r1',
            presenceId: 'p1',
            etudiantId: 'e1',
            motif: 'Medical certificate',
            status: status,
            createdAt: DateTime.now(),
          );

      expect(build('en_attente').isPending, true);
      expect(build('en_attente').isAwaitingDirector, true);
      expect(build('avis_enseignant').hasTeacherOpinion, true);
      expect(build('avis_enseignant').isAwaitingDirector, true);
      expect(build('validee').isAccepted, true);
      expect(build('validee').isResolved, true);
      expect(build('rejetee').isRejected, true);
      expect(build('rejetee').statusLabel, 'Rejected');
    });

    test('AuditLog maps Supabase rows and exposes an English label', () {
      final log = AuditLog.fromMap({
        'id': 'a1',
        'action': 'DIRECTOR_DECISION',
        'user_email': 'director@dsi31.edu',
        'target_table': 'reclamations',
        'target_id': 'r1',
        'created_at': DateTime.now().toIso8601String(),
        'new_values': {
          'description': 'Approved the claim and excused the absence.',
          'category': 'claims',
          'actor_role': 'directeur',
        },
      });

      expect(log.description, 'Approved the claim and excused the absence.');
      expect(log.category, 'claims');
      expect(log.actorRole, 'directeur');
      expect(log.actionLabel, 'Director decision issued');

      final map = log.toMap();
      expect(map['target_table'], 'reclamations');
      expect(map['action'], 'DIRECTOR_DECISION');
    });
  });
}
